import 'dart:ui';

(double, double) calculateDistanceSquared(
  Offset point,
  Offset lineStart,
  Offset lineEnd,
) {
  final a = lineEnd.dx - lineStart.dx;
  final b = lineEnd.dy - lineStart.dy;
  final a2 = a * a;
  final b2 = b * b;
  final r2 = a2 + b2;
  final tt = -(a * (lineStart.dx - point.dx) + b * (lineStart.dy - point.dy));
  if (tt <= 0) {
    return (
      (lineStart.dx - point.dx) * (lineStart.dx - point.dx) +
          (lineStart.dy - point.dy) * (lineStart.dy - point.dy),
      0,
    );
  } else if (tt >= r2) {
    return (
      (lineEnd.dx - point.dx) * (lineEnd.dx - point.dx) +
          (lineEnd.dy - point.dy) * (lineEnd.dy - point.dy),
      1,
    );
  } else {
    final f1 = a * (lineStart.dy - point.dy) - b * (lineStart.dx - point.dx);
    return ((f1 * f1) / r2, tt / r2);
  }
}
