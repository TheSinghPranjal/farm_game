import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../rig_builder.dart';
import '../shapes.dart';
import 'produce.dart';

/// Farm vehicles as rigs (side view, facing right) with separately rotating
/// wheels, plus attachments and trailer fill states
/// (VEHICLE_GAMEPLAY_SPECIFICATION.md §1).
final List<RigBuild> _rigs = [_tractor(), _tanker(), _harvester(), _truck()];

List<ArtAsset> vehicleArt() => [
      for (final r in _rigs) ...r.assets,
      ..._attachments(),
    ];

List<RigDef> vehicleRigs() => [for (final r in _rigs) r.rig];

/// Friendly wheel: dark tyre with tread bumps, cream hub, spokes (so rotation
/// is visible).
void paintWheel(Brush b, Offset c, double r, {Color hub = Palette.cream}) {
  final tread = <Offset>[];
  for (var i = 0; i < 28; i++) {
    final a = i / 28 * math.pi * 2;
    final rr = i.isEven ? r : r * 0.93;
    tread.add(c + Offset(math.cos(a), math.sin(a)) * rr);
  }
  b.shape(Shapes.blob(tread, tension: 0.3), Palette.charcoal, blotches: 0.3);
  b.shape(Shapes.circle(c, r * 0.58), hub.shade(0.05));
  for (var i = 0; i < 5; i++) {
    final a = i / 5 * math.pi * 2;
    b.line(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.52, hub.shade(0.35), width: 3);
  }
  b.shape(Shapes.circle(c, r * 0.18), Palette.barn.shade(0.1), lineWidth: 1.4, blotches: 0);
}

PartSpec _wheel(String slot, Offset c, double r) =>
    PartSpec(slot, Rect.fromCircle(center: c, radius: r + 4), (b) => paintWheel(b, c, r), pivot: c);

void _headlights(Brush b, Offset a, Offset c) {
  for (final p in [a, c]) {
    b.shape(Shapes.circle(p, 13), Palette.lemon.tint(0.4));
    b.dot(p + const Offset(2, 1), 5, Palette.ink);
    b.dot(p + const Offset(0, -2), 2, Palette.cream);
  }
}

// ---------------------------------------------------------------- tractor

RigBuild _tractor() {
  const red = Color(0xFFD9705F);
  return buildRig('vehicle/small_tractor', const Size(440, 330), [
    PartSpec('body', const Rect.fromLTRB(20, 20, 435, 300), (b) {
      b.shadow(const Rect.fromLTRB(40, 290, 420, 322));
      // Hitch.
      b.shape(Shapes.rrect(const Rect.fromLTRB(24, 222, 80, 238), 6), Palette.charcoal.tint(0.2));
      // Cab frame and roof.
      for (final x in const [100.0, 200.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x - 7, 60, x + 7, 180), 5), Palette.charcoal.tint(0.15));
      }
      b.shape(Shapes.rrect(const Rect.fromLTRB(80, 40, 222, 68), 12), Palette.cream.shade(0.04));
      // Seat and steering wheel.
      b.shape(Shapes.rrect(const Rect.fromLTRB(118, 132, 168, 176), 10), Palette.charcoal.tint(0.3));
      b.line(const Offset(196, 160), const Offset(220, 120), Palette.charcoal, width: 5);
      b.shape(Shapes.oval(const Offset(222, 118), 36, 12), Palette.charcoal, lineWidth: 1.4, blotches: 0);
      // Body + hood.
      b.shape(Shapes.blob(const [Offset(90, 180), Offset(200, 170), Offset(230, 140), Offset(392, 140), Offset(412, 160), Offset(412, 236), Offset(90, 236)], tension: 0.3), red);
      b.shape(Shapes.rrect(const Rect.fromLTRB(230, 140, 410, 158), 8), red.tint(0.2), lineWidth: 1.4);
      for (var i = 0; i < 4; i++) {
        b.line(Offset(262 + i * 24.0, 168), Offset(262 + i * 24.0, 220), red.shade(0.25), width: 2.4);
      }
      // Exhaust.
      b.shape(Shapes.rrect(const Rect.fromLTRB(318, 82, 332, 142), 6), Palette.stone.shade(0.3));
      b.shape(Shapes.rrect(const Rect.fromLTRB(314, 76, 336, 88), 4), Palette.stone.shade(0.4));
      // Mudguard over the back wheel.
      b.stroke(Shapes.curve(const [Offset(40, 220), Offset(70, 134), Offset(132, 124), Offset(210, 168)]), red.shade(0.15), width: 12);
      _headlights(b, const Offset(396, 186), const Offset(396, 216));
      b.smile(const Offset(380, 228), 18);
    }),
    _wheel('wheel_back', const Offset(130, 232), 82),
    _wheel('wheel_front', const Offset(354, 262), 46),
  ], poses: const {'idle': {}});
}

// ------------------------------------------------------------ water tanker

RigBuild _tanker() {
  const blue = Color(0xFF7FB3C9);
  return buildRig('vehicle/water_tanker', const Size(480, 320), [
    PartSpec('body', const Rect.fromLTRB(10, 30, 475, 300), (b) {
      b.shadow(const Rect.fromLTRB(30, 286, 460, 316));
      b.shape(Shapes.rrect(const Rect.fromLTRB(20, 200, 300, 236), 8), Palette.charcoal.tint(0.25));
      final tank = Shapes.rrect(const Rect.fromLTRB(30, 96, 300, 206), 54);
      b.shape(tank, blue);
      b.shape(Shapes.drop(const Offset(160, 160), 20), Palette.cream, lineWidth: 1.4, blotches: 0);
      for (final x in const [90.0, 240.0]) {
        b.line(Offset(x, 98), Offset(x, 204), blue.shade(0.25), width: 3);
      }
      // Sprinkler bar with nozzles.
      b.shape(Shapes.rrect(const Rect.fromLTRB(14, 214, 34, 260), 6), Palette.stone.shade(0.25));
      for (var i = 0; i < 3; i++) {
        b.dot(Offset(24, 226 + i * 14.0), 4, blue.shade(0.3));
      }
      // Cab.
      b.shape(Shapes.blob(const [Offset(300, 236), Offset(300, 70), Offset(380, 64), Offset(410, 140), Offset(456, 150), Offset(462, 236)], tension: 0.25), Palette.sunflower.shade(0.05));
      b.shape(Shapes.rrect(const Rect.fromLTRB(318, 86, 382, 140), 10), Palette.sky.tint(0.3), lineWidth: 1.4);
      _headlights(b, const Offset(446, 178), const Offset(446, 208));
      b.smile(const Offset(430, 222), 16);
    }),
    _wheel('wheel_back', const Offset(130, 250), 50),
    _wheel('wheel_front', const Offset(390, 252), 48),
  ], poses: const {'idle': {}});
}

// --------------------------------------------------------------- harvester

RigBuild _harvester() {
  const green = Color(0xFF7FAF6A);
  return buildRig('vehicle/harvester', const Size(540, 360), [
    PartSpec('body', const Rect.fromLTRB(10, 10, 420, 340), (b) {
      b.shadow(const Rect.fromLTRB(30, 324, 520, 354));
      // Unloading chute.
      b.stroke(Shapes.curve(const [Offset(120, 120), Offset(60, 70), Offset(20, 80)]), green.shade(0.2), width: 18);
      b.shape(Shapes.blob(const [Offset(40, 290), Offset(40, 130), Offset(250, 110), Offset(330, 150), Offset(400, 200), Offset(400, 290)], tension: 0.3), green);
      b.shape(Shapes.rrect(const Rect.fromLTRB(220, 30, 340, 150), 16), green.tint(0.15));
      b.shape(Shapes.rrect(const Rect.fromLTRB(236, 46, 326, 120), 12), Palette.sky.tint(0.3), lineWidth: 1.4);
      b.shape(Shapes.rrect(const Rect.fromLTRB(214, 22, 346, 40), 8), Palette.sunflower);
      for (var i = 0; i < 4; i++) {
        b.line(Offset(70 + i * 30.0, 190), Offset(70 + i * 30.0, 260), green.shade(0.25), width: 2.4);
      }
      _headlights(b, const Offset(388, 220), const Offset(388, 252));
    }),
    PartSpec('header', const Rect.fromLTRB(380, 160, 538, 330), (b) {
      b.shape(Shapes.rrect(const Rect.fromLTRB(392, 270, 534, 300), 10), Palette.sunflower.shade(0.1));
      b.line(const Offset(400, 230), const Offset(470, 240), Palette.charcoal, width: 6);
      b.shape(Shapes.circle(const Offset(470, 240), 48), Palette.barn.tint(0.25));
      for (var i = 0; i < 6; i++) {
        final a = i / 6 * math.pi * 2;
        b.line(const Offset(470, 240), const Offset(470, 240) + Offset(math.cos(a), math.sin(a)) * 46, Palette.barn.shade(0.2), width: 4);
      }
      b.dot(const Offset(470, 240), 8, Palette.charcoal);
    }, pivot: const Offset(470, 240)),
    _wheel('wheel_back', const Offset(110, 290), 54),
    _wheel('wheel_front', const Offset(320, 276), 70),
  ], poses: const {'idle': {}});
}

// ---------------------------------------------------------------- truck

RigBuild _truck() {
  const blue = Color(0xFF8EB6D8);
  void crate(Brush b, double x, double y, Color c, String item) {
    final r = Rect.fromLTWH(x, y, 70, 54);
    b.shape(Shapes.rrect(r, 6), Color.lerp(Palette.woodLight, c, 0.3)!);
    b.line(Offset(r.left + 6, r.center.dy), Offset(r.right - 6, r.center.dy), Palette.woodDark, width: 2);
    final paint = cropItemPainters[item] ?? fruitItemPainters[item];
    paint?.call(b, Offset(r.center.dx, r.top - 4), 14);
  }

  return buildRig('vehicle/farm_truck', const Size(520, 320), [
    PartSpec('body', const Rect.fromLTRB(10, 40, 515, 300), (b) {
      b.shadow(const Rect.fromLTRB(30, 284, 500, 314));
      b.shape(Shapes.rrect(const Rect.fromLTRB(24, 190, 330, 236), 8), Palette.wood);
      for (final x in const [24.0, 320.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x, 150, x + 12, 236), 4), Palette.woodDark);
      }
      b.shape(Shapes.blob(const [Offset(320, 240), Offset(320, 90), Offset(420, 84), Offset(446, 160), Offset(500, 170), Offset(506, 240)], tension: 0.25), blue);
      b.shape(Shapes.rrect(const Rect.fromLTRB(338, 104, 418, 158), 10), Palette.sky.tint(0.3), lineWidth: 1.4);
      _headlights(b, const Offset(492, 196), const Offset(492, 224));
      b.smile(const Offset(474, 236), 16);
    }),
    PartSpec('cargo', const Rect.fromLTRB(30, 100, 330, 195), (b) {}, variant: 'empty'),
    PartSpec('cargo', const Rect.fromLTRB(30, 100, 330, 195), (b) {
      crate(b, 40, 136, Palette.barn, 'carrot');
    }, variant: 'one'),
    PartSpec('cargo', const Rect.fromLTRB(30, 100, 330, 195), (b) {
      crate(b, 40, 136, Palette.barn, 'carrot');
      crate(b, 130, 136, Palette.leaf, 'apple');
    }, variant: 'two'),
    PartSpec('cargo', const Rect.fromLTRB(30, 100, 330, 195), (b) {
      crate(b, 40, 136, Palette.barn, 'carrot');
      crate(b, 130, 136, Palette.leaf, 'apple');
      crate(b, 220, 136, Palette.sea, 'corn');
    }, variant: 'three'),
    _wheel('wheel_back', const Offset(130, 254), 46),
    _wheel('wheel_front', const Offset(420, 254), 46),
  ], poses: const {
    'idle': {'cargo': 'empty'},
    'loaded': {'cargo': 'three'},
  });
}

// ------------------------------------------------------------ attachments

List<ArtAsset> _attachments() => [
      ArtAsset('vehicle/attachment/plough', const Size(220, 160), (b, s) {
        b.shape(Shapes.rrect(const Rect.fromLTRB(20, 40, 210, 60), 8), Palette.barn);
        for (var i = 0; i < 3; i++) {
          final x = 50.0 + i * 55;
          b.line(Offset(x, 56), Offset(x - 6, 110), Palette.charcoal.tint(0.2), width: 8);
          b.shape(Shapes.blob([Offset(x - 30, 120), Offset(x, 100), Offset(x + 6, 130), Offset(x - 16, 144)], tension: 0.5), const Color(0xFFB7C2C6));
        }
      }),
      ArtAsset('vehicle/attachment/seeder', const Size(240, 180), (b, s) {
        b.shape(Shapes.polygon(const [Offset(40, 30), Offset(200, 30), Offset(180, 110), Offset(60, 110)]), Palette.sunflower.shade(0.05));
        b.shape(Shapes.rrect(const Rect.fromLTRB(34, 20, 206, 38), 6), Palette.sunflower.shade(0.2));
        for (var i = 0; i < 4; i++) {
          paintSeed(b, Offset(80 + i * 26.0, 68), 12);
        }
        for (var i = 0; i < 4; i++) {
          b.line(Offset(76 + i * 30.0, 110), Offset(76 + i * 30.0, 150), Palette.charcoal.tint(0.3), width: 5);
          b.shape(Shapes.circle(Offset(76 + i * 30.0, 156), 10), Palette.charcoal);
        }
      }),
      for (final (v, fill) in const [('empty', 0.0), ('quarter', 0.25), ('half', 0.5), ('full', 1.0)])
        ArtAsset('vehicle/attachment/trailer_$v', const Size(320, 230), (b, s) {
          b.shadow(const Rect.fromLTRB(40, 210, 290, 228));
          if (fill > 0) {
            final top = 120 - fill * 70;
            final heap = Shapes.blob([Offset(40, 130), Offset(80, top + 10), Offset(160, top - 6), Offset(240, top + 10), Offset(280, 130)], tension: 0.7);
            b.shape(heap, Palette.sunflower.shade(0.05));
            for (var i = 0; i < (fill * 8).round(); i++) {
              final x = 70.0 + i * 26;
              final item = ['corn', 'carrot', 'potato', 'pumpkin'][i % 4];
              cropItemPainters[item]!(b, Offset(x, top + 30 + (i.isOdd ? 10 : 0)), 16);
            }
          }
          b.shape(Shapes.rrect(const Rect.fromLTRB(30, 120, 290, 190), 10), Palette.barn.tint(0.1));
          for (var i = 1; i < 4; i++) {
            b.line(Offset(30 + i * 65.0, 126), Offset(30 + i * 65.0, 184), Palette.barn.shade(0.25), width: 2.4);
          }
          b.shape(Shapes.rrect(const Rect.fromLTRB(280, 160, 318, 172), 5), Palette.charcoal.tint(0.2));
          paintWheel(b, const Offset(160, 196), 30);
        }),
    ];
