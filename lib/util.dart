import 'dart:ui';

extension OffsetExtension on Offset {
  Offset operator *(double factor) => Offset(dx * factor, dy * factor);

  Offset operator /(double divisor) => Offset(dx / divisor, dy / divisor);

  double dot(Offset other) => dx * other.dx + dy * other.dy;

  Offset withValues({double? dx, double? dy}) =>
      Offset(dx ?? this.dx, dy ?? this.dy);
}
