import 'dart:math' as math;

/// Deterministic hash-based noise so painted art is identical on every launch
/// and every platform (no dependency on dart:math Random internals).
class Noise {
  Noise(this.seed);

  final int seed;

  /// Pseudo-random value in [0, 1) for an integer lattice point.
  double hash(int n) {
    var h = (n * 374761393 + seed * 668265263) & 0x7fffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
    h = h ^ (h >> 16);
    return (h & 0xffffff) / 0x1000000;
  }

  double hash2(int x, int y) => hash(x * 73856093 ^ y * 19349663);

  /// Smooth 1D value noise in [-1, 1].
  double at(double x) {
    final i = x.floor();
    final f = x - i;
    final t = f * f * (3 - 2 * f);
    final a = hash(i) * 2 - 1;
    final b = hash(i + 1) * 2 - 1;
    return a + (b - a) * t;
  }

  /// Smooth 2D value noise in [0, 1].
  double at2(double x, double y) {
    final xi = x.floor(), yi = y.floor();
    final xf = x - xi, yf = y - yi;
    final u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
    final a = hash2(xi, yi), b = hash2(xi + 1, yi);
    final c = hash2(xi, yi + 1), d = hash2(xi + 1, yi + 1);
    return _lerp(_lerp(a, b, u), _lerp(c, d, u), v);
  }

  /// Fractal 2D noise in [0, 1].
  double fbm(double x, double y, {int octaves = 4}) {
    var sum = 0.0, amp = 0.5, freq = 1.0, norm = 0.0;
    for (var o = 0; o < octaves; o++) {
      sum += at2(x * freq, y * freq) * amp;
      norm += amp;
      amp *= 0.5;
      freq *= 2.0;
    }
    return sum / norm;
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

/// Small deterministic RNG for scattering details (grass tufts, spots...).
class SeededRandom {
  SeededRandom(int seed) : _state = (seed * 2654435761 + 1) & 0x7fffffff;

  int _state;

  double next() {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state / 0x80000000;
  }

  double range(double min, double max) => min + (max - min) * next();

  int nextInt(int max) => (next() * max).floor().clamp(0, max - 1);

  double angle() => next() * math.pi * 2;
}
