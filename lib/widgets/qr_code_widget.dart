import 'package:material_ui/material_ui.dart';

import '../theme/dynamic_theme.dart';

/// Deterministic vector QR-style matrix derived from [data].
/// Used as an optional member card shortcut without requiring external packages.
class QrCodeWidget extends StatelessWidget {
  const QrCodeWidget({
    super.key,
    required this.data,
    this.size = 180,
    this.color = const Color(0xFF2B211B),
  });

  final String data;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: CustomPaint(
        painter: _QrPainter(data: data, color: color),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter({required this.data, required this.color});

  final String data;
  final Color color;
  static const int _gridSize = 21;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _gridSize;
    final paint = Paint()..color = color;

    for (var row = 0; row < _gridSize; row++) {
      for (var col = 0; col < _gridSize; col++) {
        if (_isFinderZone(row, col)) {
          if (_isFinderFilled(row, col)) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(col * cell, row * cell, cell, cell),
                Radius.circular(cell * 0.12),
              ),
              paint,
            );
          }
          continue;
        }

        final seed = (row * 31 + col * 17 + data.hashCode.abs()) % 97;
        final charCode = data.codeUnitAt((row + col) % data.length);
        if ((seed + charCode) % 3 == 0 ||
            (row == 6 && col % 2 == 0) ||
            (col == 6 && row % 2 == 0)) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                col * cell + 0.5,
                row * cell + 0.5,
                cell - 1,
                cell - 1,
              ),
              Radius.circular(cell * 0.2),
            ),
            paint,
          );
        }
      }
    }
  }

  bool _isFinderZone(int r, int c) {
    final topLeft = r < 7 && c < 7;
    final topRight = r < 7 && c >= _gridSize - 7;
    final bottomLeft = r >= _gridSize - 7 && c < 7;
    return topLeft || topRight || bottomLeft;
  }

  bool _isFinderFilled(int r, int c) {
    final localR = r >= _gridSize - 7 ? r - (_gridSize - 7) : r;
    final localC = c >= _gridSize - 7 ? c - (_gridSize - 7) : c;
    if (localR == 0 || localR == 6 || localC == 0 || localC == 6) return true;
    if (localR >= 2 && localR <= 4 && localC >= 2 && localC <= 4) return true;
    return false;
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.color != color;
}
