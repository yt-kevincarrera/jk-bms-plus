// Draws the app icon. Run with:
//
//   dart run tool/generate_icon.dart && dart run flutter_launcher_icons
//
// The mark is "la V que carga": a V whose right arm is cut in three like a
// charge bar, the last stretch dimmed because it is not full yet. Geometry
// is docs/design/vatio-mark.svg on its 1024 grid; this file rasterises it
// with signed distances so the edges stay clean without an SVG renderer.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart';

const _size = 1024;
const _half = 56.0; // stroke 112

const _background = (0x14, 0x15, 0x16);
const _volt = (0xD4, 0xF5, 0x3C);
const _white = (0xFF, 0xFF, 0xFF);

/// The last stretch of the right arm, past the second cut.
const _dimAlpha = 0.32;

typedef _P = (double, double);

const _top = (290.0, 330.0);
const _vertex = (512.0, 744.0);
const _cut2 = (663.0, 462.5); // where the bright arm stops
const _end = (734.0, 330.0);
const _cuts = [
  ((502.0, 550.0), (682.0, 640.0)),
  ((573.0, 418.0), (753.0, 508.0)),
];
const _cutHalf = 15.0;

void main() {
  Directory('assets/icon').createSync(recursive: true);

  // Full-bleed icon (legacy launchers and iOS): the approved composition.
  _write(
    'assets/icon/icon.png',
    scale: 1,
    shift: (0, 0),
    colour: _volt,
    bg: _background,
  );

  // Adaptive layers: Android masks to as little as the centre 66 % circle,
  // so the mark is scaled down and centred on its own bounds, not the grid.
  const scale = 0.86;
  const markCentre = (512.0, 537.0);
  final shift = (
    _size / 2 - markCentre.$1 * scale,
    _size / 2 - markCentre.$2 * scale,
  );
  _write(
    'assets/icon/icon_foreground.png',
    scale: scale,
    shift: shift,
    colour: _volt,
  );
  _write(
    'assets/icon/icon_monochrome.png',
    scale: scale,
    shift: shift,
    colour: _white,
  );

  stdout.writeln(
    'Wrote assets/icon/icon.png, icon_foreground.png and icon_monochrome.png',
  );
}

void _write(
  String path, {
  required double scale,
  required (double, double) shift,
  required (int, int, int) colour,
  (int, int, int)? bg,
}) {
  final image = Image(width: _size, height: _size, numChannels: 4);
  for (var y = 0; y < _size; y++) {
    for (var x = 0; x < _size; x++) {
      // Sample at the pixel centre, in mark coordinates.
      final p = ((x + .5 - shift.$1) / scale, (y + .5 - shift.$2) / scale);
      final bright = _coverage(_brightDistance(p) * scale);
      final dim = _coverage(_dimDistance(p) * scale) * _dimAlpha;
      // Bright over dim, both the same hue: alpha union.
      final a = bright + dim * (1 - bright);
      if (bg == null) {
        image.setPixelRgba(
          x,
          y,
          colour.$1,
          colour.$2,
          colour.$3,
          (a * 255).round(),
        );
      } else {
        int mix(int c, int b) => (b + (c - b) * a).round();
        image.setPixelRgba(
          x,
          y,
          mix(colour.$1, bg.$1),
          mix(colour.$2, bg.$2),
          mix(colour.$3, bg.$3),
          255,
        );
      }
    }
  }
  File(path).writeAsBytesSync(encodePng(image));
}

/// Pixel coverage from a signed distance in pixels (negative is inside).
double _coverage(double d) => (0.5 - d).clamp(0.0, 1.0);

double _brightDistance(_P p) {
  final leftArm = _capsule(p, _top, _vertex);
  // Butt end at the second cut; the round join comes from the vertex disc.
  final rightArm = math.max(
    _capsule(p, _vertex, _cut2),
    _beyond(p, _vertex, _cut2),
  );
  return math.max(math.min(leftArm, rightArm), -_cutDistance(p));
}

double _dimDistance(_P p) =>
    math.max(_capsule(p, _cut2, _end), -_cutDistance(p));

double _cutDistance(_P p) =>
    _cuts.map((c) => _box(p, c.$1, c.$2, _cutHalf)).reduce(math.min);

/// Distance to a round-capped stroke of half-width [_half] from [a] to [b].
double _capsule(_P p, _P a, _P b) {
  final (dx, dy) = (b.$1 - a.$1, b.$2 - a.$2);
  final (px, py) = (p.$1 - a.$1, p.$2 - a.$2);
  final t = ((px * dx + py * dy) / (dx * dx + dy * dy)).clamp(0.0, 1.0);
  return _len(px - dx * t, py - dy * t) - _half;
}

/// Positive past [b] along the direction from [a]: a flat cut at [b].
double _beyond(_P p, _P a, _P b) {
  final (dx, dy) = (b.$1 - a.$1, b.$2 - a.$2);
  final l = _len(dx, dy);
  return ((p.$1 - b.$1) * dx + (p.$2 - b.$2) * dy) / l;
}

/// Distance to a butt-capped stroke of half-width [h] from [a] to [b].
double _box(_P p, _P a, _P b, double h) {
  final (dx, dy) = (b.$1 - a.$1, b.$2 - a.$2);
  final l = _len(dx, dy);
  final (ux, uy) = (dx / l, dy / l);
  final (cx, cy) = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
  final (px, py) = (p.$1 - cx, p.$2 - cy);
  final along = (px * ux + py * uy).abs() - l / 2;
  final across = (-px * uy + py * ux).abs() - h;
  final outside = _len(math.max(along, 0), math.max(across, 0));
  return outside + math.min(math.max(along, across), 0);
}

double _len(double x, double y) => math.sqrt(x * x + y * y);
