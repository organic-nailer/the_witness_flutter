import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

extension OffsetExtension on Offset {
  Offset operator *(double factor) => Offset(dx * factor, dy * factor);

  Offset operator /(double divisor) => Offset(dx / divisor, dy / divisor);

  double dot(Offset other) => dx * other.dx + dy * other.dy;

  Offset withValues({double? dx, double? dy}) =>
      Offset(dx ?? this.dx, dy ?? this.dy);
}

extension Matrix4Extension on Matrix4 {
  Offset transformOffset(Offset offset) {
    final transformed = transform(Vector4(offset.dx, offset.dy, 0.0, 1.0));
    return Offset(transformed[0], transformed[1]);
  }
}
