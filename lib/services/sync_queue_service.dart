import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SyncStatus {
  synced('Synchronisé'),
  pending('En attente'),
  error('Erreur');

  const SyncStatus(this.label);
  final String label;

  static SyncStatus fromName(String? raw) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SyncStatus.pending,
    );
  }
}

enum SyncEntityType {
  client,
  sale,
  expense,
  stock,
  settings,
  salon;

  static SyncEntityType fromName(String? raw) {
    return SyncEntityType.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SyncEntityType.settings,
    );
  }
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.salonId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.createdAt,
    this.status = SyncStatus.pending,
    this.retryCount = 0,
    this.lastError,
  });

  final String id;
  final String salonId;
  final SyncEntityType entityType;
  final String entityId;
  final String operation; // 'upsert' | 'delete'
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final SyncStatus status;
  final int retryCount;
  final String? lastError;

  SyncQueueItem copyWith({
    SyncStatus? status,
    int? retryCount,
    String? lastError,
    bool clearError = false,
  }) {
    return SyncQueueItem(
      id: id,
      salonId: salonId,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      createdAt: createdAt,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'salonId': salonId,
    'entityType': entityType.name,
    'entityId': entityId,
    'operation': operation,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'retryCount': retryCount,
    'lastError': lastError,
  };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    return SyncQueueItem(
      id: json['id'] as String,
      salonId: json['salonId'] as String,
      entityType: SyncEntityType.fromName(json['entityType'] as String?),
      entityId: json['entityId'] as String,
      operation: json['operation'] as String? ?? 'upsert',
      payload: (json['payload'] as Map<String, dynamic>?) ?? const {},
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: SyncStatus.fromName(json['status'] as String?),
      retryCount: json['retryCount'] as int? ?? 0,
      lastError: json['lastError'] as String?,
    );
  }
}

/// Offline-first persistent synchronization queue.
///
/// Stores pending mutations locally with UUIDs and timestamps, deduplicating
/// repeated updates to the same entity (last-write-wins conflict resolution).
class SyncQueueService extends ChangeNotifier {
  static const String _storageKey = 'salon_fidele_sync_queue_v1';
  static final Random _random = Random();

  final List<SyncQueueItem> _items = [];
  bool _loaded = false;

  List<SyncQueueItem> get items => List.unmodifiable(_items);
  bool get isLoaded => _loaded;

  int get pendingCount =>
      _items.where((i) => i.status == SyncStatus.pending).length;
  int get errorCount =>
      _items.where((i) => i.status == SyncStatus.error).length;

  SyncStatus get overallStatus {
    if (errorCount > 0) return SyncStatus.error;
    if (pendingCount > 0) return SyncStatus.pending;
    return SyncStatus.synced;
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded.map(
              (e) => SyncQueueItem.fromJson(e as Map<String, dynamic>),
            ),
          );
      }
    } catch (_) {
      // Safe fallback in test or corrupted cache scenarios.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// Generates a compact UUID-v4-style unique identifier without extra deps.
  static String generateUuid() {
    String hex(int length) => List.generate(
      length,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${hex(4)}-${hex(12)}';
  }

  /// Enqueues an offline mutation, collapsing older pending mutations for the
  /// same `(salonId, entityType, entityId)` using last-write-wins.
  Future<SyncQueueItem> enqueue({
    required String salonId,
    required SyncEntityType entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
  }) async {
    _items.removeWhere(
      (i) =>
          i.status == SyncStatus.pending &&
          i.salonId == salonId &&
          i.entityType == entityType &&
          i.entityId == entityId,
    );

    final item = SyncQueueItem(
      id: generateUuid(),
      salonId: salonId,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      createdAt: DateTime.now(),
      status: SyncStatus.pending,
    );

    _items.add(item);
    notifyListeners();
    await _persist();
    return item;
  }

  /// Attempts to flush pending/error items using [sender].
  Future<void> flush(
    Future<void> Function(SyncQueueItem item) sender,
  ) async {
    if (_items.isEmpty) return;

    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.status == SyncStatus.synced) continue;
      try {
        await sender(item);
        _items[i] = item.copyWith(status: SyncStatus.synced, clearError: true);
        changed = true;
      } catch (e) {
        _items[i] = item.copyWith(
          status: SyncStatus.error,
          retryCount: item.retryCount + 1,
          lastError: e.toString(),
        );
        changed = true;
      }
    }

    // Prune synced items older than 24h to keep local storage lean.
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    _items.removeWhere(
      (i) => i.status == SyncStatus.synced && i.createdAt.isBefore(cutoff),
    );

    if (changed) {
      notifyListeners();
      await _persist();
    }
  }
}
