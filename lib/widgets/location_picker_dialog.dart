import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../theme/dynamic_theme.dart';

/// Result returned by [showLocationPickerDialog].
class PickedLocation {
  const PickedLocation({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;
}

/// Opens an interactive OpenStreetMap picker dialog so the salon owner can
/// either tap on the map, search a neighborhood, or use GPS to fill their
/// `Ville / Quartier` and save coordinates (no paid API key required).
Future<PickedLocation?> showLocationPickerDialog(
  BuildContext context, {
  String initialQuery = '',
  double? initialLatitude,
  double? initialLongitude,
  Color? accentColor,
}) {
  return showModalBottomSheet<PickedLocation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _LocationPickerSheet(
      initialQuery: initialQuery,
      initialLatitude: initialLatitude,
      initialLongitude: initialLongitude,
      accentColor: accentColor ?? AppColors.textPrimary,
    ),
  );
}

class _LocationPickerSheet extends StatefulWidget {
  const _LocationPickerSheet({
    required this.initialQuery,
    required this.initialLatitude,
    required this.initialLongitude,
    required this.accentColor,
  });

  final String initialQuery;
  final double? initialLatitude;
  final double? initialLongitude;
  final Color accentColor;

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  static const _defaultCenter = LatLng(4.0511, 9.7679); // Douala
  static const _userAgent = 'SalonFideleApp/1.0 (https://salonfidele.app)';

  final MapController _mapController = MapController();
  late final TextEditingController _searchCtrl;

  late LatLng _selected;
  String _resolvedLabel = '';
  bool _isResolving = false;
  bool _isLocating = false;
  bool _isSearching = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.initialQuery.trim());
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selected = LatLng(widget.initialLatitude!, widget.initialLongitude!);
      _resolvedLabel = widget.initialQuery.trim();
    } else {
      _selected = _defaultCenter;
      _resolvedLabel = widget.initialQuery.trim();
      if (widget.initialQuery.trim().isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _searchAddress(widget.initialQuery.trim(), silent: true);
        });
      }
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateWithGps() async {
    setState(() {
      _isLocating = true;
      _statusMessage = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _statusMessage =
              'Activez le GPS sur votre téléphone ou touchez la carte.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _statusMessage =
              'Autorisation de localisation refusée. Touchez la carte manuellement.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() => _selected = point);
      _mapController.move(point, 16);
      await _reverseGeocode(point);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Position GPS indisponible. Vous pouvez déplacer le repère sur la carte.';
      });
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _searchAddress(String query, {bool silent = false}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _isSearching = true;
      if (!silent) _statusMessage = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'limit': '1',
        'addressdetails': '1',
        'accept-language': 'fr',
      });
      final response = await http
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) {
        if (!mounted) return;
        if (!silent) {
          setState(() {
            _statusMessage =
                'Aucun lieu trouvé pour « $trimmed ». Touchez directement la carte.';
          });
        }
        return;
      }
      final first = list.first as Map<String, dynamic>;
      final lat = double.tryParse(first['lat']?.toString() ?? '');
      final lon = double.tryParse(first['lon']?.toString() ?? '');
      if (lat == null || lon == null) return;
      final point = LatLng(lat, lon);
      final label = _formatLabelFromNominatim(first, fallback: trimmed);
      if (!mounted) return;
      setState(() {
        _selected = point;
        _resolvedLabel = label;
      });
      _mapController.move(point, 14.5);
    } catch (_) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _statusMessage =
              'Recherche hors-ligne impossible. Touchez la carte ou écrivez votre ville.';
        });
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _reverseGeocode(LatLng point) async {
    setState(() {
      _isResolving = true;
      _statusMessage = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'format': 'jsonv2',
        'zoom': '16',
        'addressdetails': '1',
        'accept-language': 'fr',
      });
      final response = await http
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final label = _formatLabelFromNominatim(
        data,
        fallback: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _resolvedLabel = label;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_resolvedLabel.trim().isEmpty) {
          _resolvedLabel = _searchCtrl.text.trim().isNotEmpty
              ? _searchCtrl.text.trim()
              : '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
        }
        _statusMessage =
            'Adresse non résolue hors-ligne — les coordonnées GPS seront tout de même enregistrées.';
      });
    } finally {
      if (mounted) setState(() => _isResolving = false);
    }
  }

  String _formatLabelFromNominatim(
    Map<String, dynamic> data, {
    String fallback = '',
  }) {
    final addr = data['address'] as Map<String, dynamic>? ?? const {};
    final city = (addr['city'] ??
            addr['town'] ??
            addr['village'] ??
            addr['municipality'] ??
            addr['state'] ??
            '')
        .toString()
        .trim();
    final district = (addr['suburb'] ??
            addr['neighbourhood'] ??
            addr['quarter'] ??
            addr['city_district'] ??
            addr['road'] ??
            '')
        .toString()
        .trim();

    if (city.isNotEmpty &&
        district.isNotEmpty &&
        district.toLowerCase() != city.toLowerCase()) {
      return _truncate('$city, $district', 80);
    }
    if (city.isNotEmpty) return _truncate(city, 80);
    if (district.isNotEmpty) return _truncate(district, 80);
    final display = (data['display_name'] ?? '').toString().trim();
    if (display.isNotEmpty) {
      final parts = display
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(2)
          .join(', ');
      if (parts.isNotEmpty) return _truncate(parts, 80);
    }
    return _truncate(fallback, 80);
  }

  String _truncate(String value, int maxLen) {
    final trimmed = value.trim();
    if (trimmed.length <= maxLen) return trimmed;
    return trimmed.substring(0, maxLen).trim();
  }

  void _onMapTap(TapPosition _, LatLng point) {
    setState(() => _selected = point);
    _reverseGeocode(point);
  }

  void _confirm() {
    final label = _resolvedLabel.trim().isNotEmpty
        ? _resolvedLabel.trim()
        : (_searchCtrl.text.trim().isNotEmpty
            ? _searchCtrl.text.trim()
            : 'Douala');
    Navigator.of(context).pop(
      PickedLocation(
        label: _truncate(label, 80),
        latitude: _selected.latitude,
        longitude: _selected.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.82;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.map_outlined, color: widget.accentColor),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Localiser le salon sur la carte',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (v) => _searchAddress(v),
                      decoration: InputDecoration(
                        hintText: 'Ex. Douala, Bonapriso…',
                        isDense: true,
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _isSearching
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Rechercher',
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    _searchAddress(_searchCtrl.text),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Ma position GPS',
                    onPressed: _isLocating ? null : _locateWithGps,
                    icon: _isLocating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded),
                  ),
                ],
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWarm,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _selected,
                          initialZoom: widget.initialLatitude != null ? 15.5 : 12.5,
                          onTap: _onMapTap,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.latelier.salon_fidelite',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _selected,
                                width: 48,
                                height: 48,
                                alignment: Alignment.topCenter,
                                child: Icon(
                                  Icons.location_pin,
                                  size: 46,
                                  color: widget.accentColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '© OpenStreetMap • Touchez la carte pour placer le repère',
                            style: TextStyle(fontSize: 10.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.place_rounded,
                      color: widget.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isResolving
                                ? 'Recherche de l’adresse…'
                                : (_resolvedLabel.isNotEmpty
                                    ? _resolvedLabel
                                    : 'Touchez la carte pour sélectionner'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _isResolving ? null : _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.check_rounded, size: 19),
                label: const Text('Utiliser cette localisation'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
