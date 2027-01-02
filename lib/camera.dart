import 'dart:math';
import 'flight.dart';
import 'model.dart';

/// Meter-based centre-line camera. Keep the near baseline in frame as
/// elevation changes, without resizing people or equipment independently.
class CourtCamera {
  final double width, height, focal;
  // A longer lens reduces the difference between the two baseline widths.
  static const distance = 21.5;
  final double range;
  static const matEnd = 7.1;
  static const sideStand = 4.32;
  static const rearStand = 6.70 + 1.65 + .42;
  final double vertical, depth, centre;

  factory CourtCamera(
    double width,
    double height, {
    double distance = CourtCamera.distance,
    double pitch = .715,
  }) {
    // Fit the near baseline and the high far-court contact zone once.
    // The shuttle, feathers and trail use the same projection as the floor.
    const near = .978, nearY = 6.7, top = .011;
    // Keep a lower broadcast angle in landscape. Tilt down only when
    // narrower windows would otherwise leave unused space above the court.
    final angle = (pitch + max(0.0, 1.62 - width / height) * .38).clamp(
      pitch,
      .87,
    );
    final v = sin(angle), d = cos(angle);
    final nearDepth = distance - nearY * d;
    double elevation(double y, double z) =>
        (v * y + d * z) / (distance + d * y - v * z);
    // Include the magnified feathers as well as the cork. The upper flight
    // boundary is linear on each half. The near side peaks at the net.
    double featherEdge(double y) =>
        elevation(y, Flight.ceiling(y, Flight.highTop) + .18);
    final upper = max(
      max(elevation(5.42, 2.94), elevation(6.7, 2.18)),
      max(featherEdge(0), featherEdge(7.0)),
    );
    final span = upper - elevation(-nearY, 0);
    final zoom = min(
      height * (near - top) / span,
      width * .514 * nearDepth / 6.1,
    );
    return CourtCamera._(
      width,
      height,
      zoom,
      distance,
      v,
      d,
      near - zoom * nearY * v / (height * nearDepth),
    );
  }

  CourtCamera._(
    this.width,
    this.height,
    this.focal,
    this.range,
    this.vertical,
    this.depth,
    this.centre,
  );
  double scale(P p) => focal / (range + depth * p.y - vertical * p.z);
  P project(P p) {
    final f = scale(p);
    return P(
      width * .5 + p.x * f,
      height * centre - (vertical * p.y + depth * p.z) * f,
    );
  }
}
