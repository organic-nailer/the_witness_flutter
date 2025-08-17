import 'package:flutter_test/flutter_test.dart';
import 'package:the_witness_flutter/puzzle/logic/tap_solver.dart';

void main() {
  group("calculateDistanceSquared", () {
    test("returns correct distance when point is before line start", () {
      final result = calculateDistanceSquared(
        Offset(1, 1),
        Offset(2, 2),
        Offset(3, 3),
      );
      expect(result, equals((2.0, 0.0)));
    });

    test("returns correct distance when point is after line end", () {
      final result = calculateDistanceSquared(
        Offset(4, 4),
        Offset(2, 2),
        Offset(3, 3),
      );
      expect(result, equals((2.0, 1.0)));
    });

    test("returns correct distance when point is on the line segment", () {
      final result = calculateDistanceSquared(
        Offset(2, 3),
        Offset(2, 2),
        Offset(3, 3),
      );
      expect(result, equals((0.5, 0.5)));
    });
  });
}
