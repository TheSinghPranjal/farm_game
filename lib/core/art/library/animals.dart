import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../rig_builder.dart';
import '../shapes.dart';

/// Original farm animal characters as animation rigs (ASSET_BIBLE.md §5):
/// Bobo the Cow, Chiku the Chicken, Wooly the Sheep, Gigi the Goat,
/// Coco the Rabbit, Pinky the Pig, Daisy the Duck, Ruby the Horse.
/// Plus pond koi, bees and hives.
const animalIds = ['cow', 'chicken', 'sheep', 'goat', 'rabbit', 'pig', 'duck', 'horse'];

final List<RigBuild> _rigs = [_cow(), _chicken(), _sheep(), _goat(), _rabbit(), _pig(), _duck(), _horse()];

List<ArtAsset> animalArt() => [
      for (final r in _rigs) ...r.assets,
      ..._pondAndBees(),
    ];

List<RigDef> animalRigs() => [for (final r in _rigs) r.rig];

const _poses = {
  'idle': <String, String>{},
  'happy': {'eyes': 'happy', 'mouth': 'open'},
  'sleep': {'eyes': 'closed'},
};

// ------------------------------------------------------------------ helpers

/// Eye and mouth variant parts for a face.
List<PartSpec> _face({
  required Offset left,
  required Offset right,
  required double r,
  required Offset mouth,
  required double mouthW,
  Color mouthColor = Palette.ink,
}) {
  final eyesRect = Rect.fromPoints(left, right).inflate(r * 2.2);
  final mouthRect = Rect.fromCenter(center: mouth + Offset(0, mouthW * 0.2), width: mouthW * 1.6, height: mouthW * 1.3);
  return [
    PartSpec('eyes', eyesRect, (b) {
      b.eye(left, r);
      b.eye(right, r);
    }),
    PartSpec('eyes', eyesRect, (b) {
      b.closedEye(left, r);
      b.closedEye(right, r);
    }, variant: 'closed'),
    PartSpec('eyes', eyesRect, (b) {
      b.happyEye(left, r);
      b.happyEye(right, r);
    }, variant: 'happy'),
    PartSpec('mouth', mouthRect, (b) => b.smile(mouth, mouthW, color: mouthColor)),
    PartSpec('mouth', mouthRect, (b) {
      final p = Path()
        ..moveTo(mouth.dx - mouthW / 2, mouth.dy)
        ..quadraticBezierTo(mouth.dx, mouth.dy + mouthW * 0.9, mouth.dx + mouthW / 2, mouth.dy)
        ..close();
      b.shape(p, const Color(0xFFD9707A), line: mouthColor, lineWidth: 1.6, blotches: 0, bloom: false, wobble: 0.4);
    }, variant: 'open'),
  ];
}

void _leg(Brush b, double x, double top, double bottom, double w, Color color, {Color? hoof}) {
  b.shape(Shapes.rrect(Rect.fromLTRB(x - w / 2, top, x + w / 2, bottom), w / 2), color, blotches: 0.3);
  if (hoof != null) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - w / 2 - 1, bottom - w * 0.55, x + w / 2 + 1, bottom), w * 0.3), hoof, lineWidth: 1.6, blotches: 0);
  }
}

void _ground(Brush b, Offset c, double w) => b.shadow(Rect.fromCenter(center: c, width: w, height: w * 0.12));

// ---------------------------------------------------------------------- cow

RigBuild _cow() {
  const cream = Color(0xFFF7EEDF);
  const patch = Color(0xFFB08465);
  const size = Size(420, 360);
  return buildRig('animal/cow', size, [
    PartSpec('tail', const Rect.fromLTRB(10, 150, 100, 300), (b) {
      b.stroke(Shapes.curve(const [Offset(80, 170), Offset(50, 200), Offset(42, 260)]), cream.pencil, width: 7);
      b.stroke(Shapes.curve(const [Offset(80, 170), Offset(50, 200), Offset(42, 260)]), cream, width: 4);
      b.shape(Shapes.drop(const Offset(42, 276), 14), patch);
    }, pivot: const Offset(82, 172)),
    PartSpec('body', const Rect.fromLTRB(40, 100, 330, 352), (b) {
      _ground(b, const Offset(185, 340), 270);
      for (final x in const [105.0, 245.0]) {
        _leg(b, x, 230, 336, 34, cream.shade(0.06), hoof: Palette.charcoal.tint(0.2));
      }
      final body = Shapes.blob(const [Offset(70, 200), Offset(100, 140), Offset(190, 122), Offset(285, 140), Offset(318, 200), Offset(290, 262), Offset(185, 280), Offset(90, 262)]);
      b.shape(body, cream);
      b.canvas.save();
      b.canvas.clipPath(body);
      b.shape(Shapes.puffy(const Offset(130, 170), 50, 38, bumps: 5, bumpiness: 0.2), patch, outline: false);
      b.shape(Shapes.puffy(const Offset(245, 230), 38, 30, bumps: 5, bumpiness: 0.25, phase: 1), patch, outline: false);
      b.canvas.restore();
      for (final x in const [140.0, 210.0]) {
        _leg(b, x, 240, 342, 36, cream, hoof: Palette.charcoal.tint(0.2));
      }
    }),
    PartSpec('head', const Rect.fromLTRB(220, 40, 410, 250), (b) {
      // Horns and ears behind the head.
      b.shape(Shapes.blob(const [Offset(272, 70), Offset(262, 46), Offset(282, 62)], tension: 0.5), Palette.cream.shade(0.1), lineWidth: 1.6);
      b.shape(Shapes.blob(const [Offset(340, 68), Offset(356, 44), Offset(352, 70)], tension: 0.5), Palette.cream.shade(0.1), lineWidth: 1.6);
      b.shape(Shapes.leaf(const Offset(258, 100), const Offset(222, 140), 34, bend: 0.15), patch); // floppy ear
      b.shape(Shapes.leaf(const Offset(358, 92), const Offset(398, 84), 30), cream.shade(0.05));
      final head = Shapes.blob(const [Offset(256, 110), Offset(275, 72), Offset(310, 62), Offset(350, 74), Offset(366, 112), Offset(360, 160), Offset(256, 160)]);
      b.shape(head, cream);
      b.shape(Shapes.puffy(const Offset(282, 86), 22, 16, bumps: 4), patch, outline: false, blotches: 0);
      // Muzzle.
      b.shape(Shapes.oval(const Offset(312, 178), 112, 72), Palette.pink.tint(0.2));
      b.dot(const Offset(292, 170), 5, Palette.brown.tint(0.2));
      b.dot(const Offset(332, 170), 5, Palette.brown.tint(0.2));
      b.blush(const Offset(268, 140), 12);
      b.blush(const Offset(358, 138), 12);
      // Bell on a blue ribbon.
      b.shape(Shapes.rrect(const Rect.fromLTRB(268, 210, 350, 222), 6), Palette.sea);
      b.shape(Shapes.blob(const [Offset(298, 220), Offset(320, 220), Offset(326, 246), Offset(292, 246)], tension: 0.4), Palette.sunflower);
    }, pivot: const Offset(280, 200)),
    ..._face(left: const Offset(288, 118), right: const Offset(334, 118), r: 8, mouth: const Offset(312, 192), mouthW: 26),
  ], poses: _poses);
}

// ------------------------------------------------------------------ chicken

RigBuild _chicken() {
  const white = Color(0xFFFBF6EE);
  const comb = Color(0xFFE0705E);
  const size = Size(280, 280);
  return buildRig('animal/chicken', size, [
    PartSpec('tail', const Rect.fromLTRB(10, 70, 100, 190), (b) {
      for (var i = 0; i < 3; i++) {
        b.shape(Shapes.leaf(const Offset(84, 164), Offset(22 + i * 12.0, 84 + i * 24.0), 40), i == 1 ? white.shade(0.06) : white);
      }
    }, pivot: const Offset(80, 160)),
    PartSpec('body', const Rect.fromLTRB(40, 80, 250, 275), (b) {
      _ground(b, const Offset(140, 262), 170);
      for (final x in const [118.0, 160.0]) {
        b.stroke(Shapes.curve([Offset(x, 220), Offset(x, 256)]), Palette.sunflower.shade(0.2), width: 5);
        b.stroke(Shapes.curve([Offset(x - 12, 260), Offset(x, 254), Offset(x + 14, 260)]), Palette.sunflower.shade(0.2), width: 4);
      }
      final body = Shapes.blob(const [Offset(60, 160), Offset(90, 112), Offset(150, 96), Offset(215, 120), Offset(232, 170), Offset(200, 225), Offset(130, 236), Offset(72, 210)]);
      b.shape(body, white);
      b.shape(Shapes.blob(const [Offset(100, 160), Offset(150, 140), Offset(176, 170), Offset(150, 200), Offset(106, 192)]), white.shade(0.06));
      b.stroke(Shapes.curve(const [Offset(120, 172), Offset(140, 182), Offset(160, 176)]), white.pencil, width: 1.4, alpha: 0.6);
    }),
    PartSpec('head', const Rect.fromLTRB(140, 10, 275, 160), (b) {
      b.shape(Shapes.puffy(const Offset(196, 40), 22, 16, bumps: 3, bumpiness: 0.35, phase: -1.6), comb);
      b.shape(Shapes.circle(const Offset(198, 88), 50), white);
      b.shape(Shapes.blob(const [Offset(238, 86), Offset(268, 96), Offset(238, 108)], tension: 0.3), Palette.sunflower.shade(0.05), lineWidth: 1.6);
      b.shape(Shapes.drop(const Offset(236, 124), 9), comb, lineWidth: 1.4);
      b.blush(const Offset(220, 106), 9);
    }, pivot: const Offset(180, 130)),
    ..._face(left: const Offset(196, 80), right: const Offset(226, 78), r: 6.5, mouth: const Offset(252, 112), mouthW: 0.1),
  ], poses: _poses);
}

// -------------------------------------------------------------------- sheep

RigBuild _sheep() {
  const wool = Color(0xFFFBF5EA);
  const face = Color(0xFF9A8B7E);
  const size = Size(400, 340);
  void legs(Brush b) {
    for (final x in const [110.0, 150.0, 220.0, 260.0]) {
      _leg(b, x, 220, 322, 24, face, hoof: Palette.charcoal);
    }
  }

  return buildRig('animal/sheep', size, [
    PartSpec('tail', const Rect.fromLTRB(20, 140, 110, 230), (b) {
      b.shape(Shapes.puffy(const Offset(66, 182), 26, 22, bumps: 5, bumpiness: 0.25), wool);
    }, pivot: const Offset(88, 182)),
    PartSpec('body', const Rect.fromLTRB(40, 70, 340, 335), (b) {
      _ground(b, const Offset(185, 322), 250);
      legs(b);
      b.shape(Shapes.puffy(const Offset(185, 175), 135, 90, bumps: 11, bumpiness: 0.16), wool);
      for (var i = 0; i < 8; i++) {
        final a = i * 0.9;
        final p = const Offset(185, 175) + Offset(math.cos(a) * 80, math.sin(a) * 45);
        b.stroke(Shapes.curve([p, p + const Offset(8, -8), p + const Offset(16, 0)]), wool.pencil, width: 1.4, alpha: 0.5);
      }
    }),
    PartSpec('body', const Rect.fromLTRB(40, 70, 340, 335), (b) {
      _ground(b, const Offset(185, 322), 250);
      legs(b);
      b.shape(Shapes.puffy(const Offset(185, 190), 110, 68, bumps: 14, bumpiness: 0.07), wool.shade(0.03));
    }, variant: 'sheared'),
    PartSpec('head', const Rect.fromLTRB(240, 40, 395, 240), (b) {
      b.shape(Shapes.leaf(const Offset(270, 118), const Offset(244, 150), 26), face.tint(0.1));
      b.shape(Shapes.leaf(const Offset(350, 112), const Offset(390, 124), 26), face.tint(0.1));
      b.shape(Shapes.blob(const [Offset(268, 110), Offset(310, 84), Offset(352, 108), Offset(348, 180), Offset(312, 206), Offset(276, 180)]), face);
      b.shape(Shapes.puffy(const Offset(310, 86), 44, 24, bumps: 6, bumpiness: 0.25), wool);
      // Pastel pink bow.
      for (final s in const [-1.0, 1.0]) {
        b.shape(Shapes.blob([const Offset(340, 70), Offset(340 + s * 20, 56), Offset(340 + s * 22, 80)], tension: 0.5), Palette.pink, lineWidth: 1.4);
      }
      b.blush(const Offset(286, 168), 10);
      b.blush(const Offset(338, 168), 10);
    }, pivot: const Offset(290, 190)),
    ..._face(left: const Offset(292, 140), right: const Offset(330, 140), r: 7, mouth: const Offset(311, 186), mouthW: 18, mouthColor: Palette.cream),
  ], poses: {..._poses, 'sheared': {'body': 'sheared'}});
}

// --------------------------------------------------------------------- goat

RigBuild _goat() {
  const coat = Color(0xFFE3D8C6);
  const size = Size(380, 360);
  return buildRig('animal/goat', size, [
    PartSpec('tail', const Rect.fromLTRB(40, 110, 110, 190), (b) {
      b.shape(Shapes.leaf(const Offset(86, 166), const Offset(62, 120), 22), coat.shade(0.05));
    }, pivot: const Offset(86, 166)),
    PartSpec('body', const Rect.fromLTRB(50, 110, 320, 355), (b) {
      _ground(b, const Offset(185, 342), 230);
      for (final x in const [108.0, 238.0]) {
        _leg(b, x, 210, 336, 22, coat.shade(0.08), hoof: Palette.charcoal);
      }
      b.shape(Shapes.blob(const [Offset(80, 190), Offset(110, 150), Offset(190, 140), Offset(270, 150), Offset(300, 195), Offset(270, 240), Offset(185, 250), Offset(100, 236)]), coat);
      for (final x in const [138.0, 210.0]) {
        _leg(b, x, 220, 342, 24, coat, hoof: Palette.charcoal);
      }
      // Bell collar.
      b.shape(Shapes.rrect(const Rect.fromLTRB(250, 168, 300, 180), 5), Palette.barn);
      b.shape(Shapes.circle(const Offset(276, 192), 10), Palette.sunflower);
    }),
    PartSpec('head', const Rect.fromLTRB(220, 20, 375, 230), (b) {
      for (final p in const [[Offset(280, 70), Offset(262, 36)], [Offset(318, 66), Offset(320, 30)]]) {
        b.stroke(Shapes.curve([p[0], p[0] + const Offset(-6, -18), p[1]]), Palette.stone.shade(0.2), width: 10);
      }
      b.shape(Shapes.leaf(const Offset(266, 96), const Offset(224, 110), 26), coat.shade(0.06));
      b.shape(Shapes.leaf(const Offset(338, 92), const Offset(372, 104), 26), coat.shade(0.06));
      b.shape(Shapes.blob(const [Offset(262, 100), Offset(300, 66), Offset(340, 96), Offset(332, 176), Offset(300, 196), Offset(272, 176)]), coat);
      b.shape(Shapes.leaf(const Offset(300, 190), const Offset(296, 228), 20), Palette.cream);
      b.dot(const Offset(292, 182), 3, Palette.ink.tint(0.3));
      b.dot(const Offset(308, 182), 3, Palette.ink.tint(0.3));
      b.blush(const Offset(278, 156), 9);
      b.blush(const Offset(326, 154), 9);
    }, pivot: const Offset(280, 170)),
    ..._face(left: const Offset(284, 128), right: const Offset(318, 126), r: 7, mouth: const Offset(301, 166), mouthW: 0.1),
  ], poses: _poses);
}

// ------------------------------------------------------------------- rabbit

RigBuild _rabbit() {
  const fur = Color(0xFFE6C29A);
  const size = Size(280, 320);
  return buildRig('animal/rabbit', size, [
    PartSpec('tail', const Rect.fromLTRB(20, 190, 90, 260), (b) {
      b.shape(Shapes.puffy(const Offset(52, 226), 22, 20, bumps: 5), Palette.cream);
    }, pivot: const Offset(66, 226)),
    PartSpec('body', const Rect.fromLTRB(30, 150, 240, 315), (b) {
      _ground(b, const Offset(140, 302), 170);
      b.shape(Shapes.oval(const Offset(80, 284), 70, 30), fur.shade(0.05)); // back foot
      b.shape(Shapes.blob(const [Offset(60, 240), Offset(90, 186), Offset(150, 172), Offset(200, 200), Offset(206, 262), Offset(150, 296), Offset(80, 290)]), fur);
      b.shape(Shapes.oval(const Offset(170, 290), 44, 22), fur.tint(0.1));
      b.shape(Shapes.oval(const Offset(150, 248), 62, 64), Palette.cream.shade(0.03), outline: false);
    }),
    PartSpec('head', const Rect.fromLTRB(110, 5, 275, 220), (b) {
      b.shape(Shapes.leaf(const Offset(168, 100), const Offset(150, 14), 40, bend: -0.05), fur);
      b.shape(Shapes.leaf(const Offset(170, 96), const Offset(156, 30), 18), Palette.pink.tint(0.2), outline: false, blotches: 0);
      b.shape(Shapes.leaf(const Offset(200, 96), const Offset(250, 30), 40, bend: 0.1), fur.shade(0.05));
      b.shape(Shapes.circle(const Offset(190, 130), 58), fur);
      b.shape(Shapes.heart(const Offset(206, 146), 7), Palette.pink.shade(0.1), lineWidth: 1.2, blotches: 0);
      b.blush(const Offset(166, 150), 10);
      b.blush(const Offset(232, 146), 10);
      // Carrot-orange bandana.
      b.shape(Shapes.blob(const [Offset(146, 178), Offset(232, 176), Offset(196, 214)], tension: 0.3), Palette.carrot);
    }, pivot: const Offset(180, 180)),
    ..._face(left: const Offset(176, 124), right: const Offset(220, 122), r: 7.5, mouth: const Offset(206, 158), mouthW: 14),
  ], poses: _poses);
}

// ---------------------------------------------------------------------- pig

RigBuild _pig() {
  const pink = Color(0xFFF4B9B4);
  const size = Size(360, 300);
  return buildRig('animal/pig', size, [
    PartSpec('tail', const Rect.fromLTRB(10, 120, 90, 200), (b) {
      b.stroke(Shapes.curve(const [Offset(72, 160), Offset(50, 150), Offset(40, 170), Offset(56, 180), Offset(48, 140)]), pink.shade(0.15), width: 5);
    }, pivot: const Offset(72, 160)),
    PartSpec('body', const Rect.fromLTRB(40, 90, 300, 295), (b) {
      _ground(b, const Offset(170, 282), 240);
      for (final x in const [100.0, 230.0]) {
        _leg(b, x, 220, 276, 30, pink.shade(0.1), hoof: Palette.pink.shade(0.3));
      }
      final body = Shapes.blob(const [Offset(62, 180), Offset(90, 125), Offset(175, 108), Offset(260, 125), Offset(290, 180), Offset(255, 238), Offset(170, 252), Offset(85, 238)]);
      b.shape(body, pink);
      for (final x in const [132.0, 202.0]) {
        _leg(b, x, 226, 282, 32, pink, hoof: Palette.pink.shade(0.3));
      }
      // Mud spots on the tummy.
      for (final o in const [Offset(150, 222), Offset(196, 214), Offset(120, 200)]) {
        b.shape(Shapes.puffy(o, 12, 8, bumps: 4, bumpiness: 0.3), Palette.soil.tint(0.1), lineWidth: 1, blotches: 0);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(200, 30, 355, 230), (b) {
      b.shape(Shapes.triangle(const Offset(232, 96), const Offset(226, 46), const Offset(266, 76)), pink.shade(0.06));
      b.shape(Shapes.triangle(const Offset(310, 76), const Offset(344, 50), const Offset(336, 98)), pink.shade(0.06));
      b.shape(Shapes.circle(const Offset(284, 136), 68), pink);
      b.shape(Shapes.oval(const Offset(296, 162), 60, 40), pink.shade(0.1));
      b.dot(const Offset(286, 162), 5, pink.shade(0.5));
      b.dot(const Offset(306, 162), 5, pink.shade(0.5));
      b.blush(const Offset(240, 150), 12);
      b.blush(const Offset(338, 146), 11);
    }, pivot: const Offset(250, 190)),
    ..._face(left: const Offset(262, 116), right: const Offset(316, 114), r: 7.5, mouth: const Offset(296, 192), mouthW: 22),
  ], poses: _poses);
}

// --------------------------------------------------------------------- duck

RigBuild _duck() {
  const white = Color(0xFFFCF8F0);
  const bill = Color(0xFFF2A14A);
  const size = Size(290, 280);
  return buildRig('animal/duck', size, [
    PartSpec('tail', const Rect.fromLTRB(10, 110, 90, 190), (b) {
      b.shape(Shapes.blob(const [Offset(84, 176), Offset(52, 150), Offset(28, 118), Offset(66, 132), Offset(88, 150)], tension: 0.8), white);
    }, pivot: const Offset(80, 165)),
    PartSpec('body', const Rect.fromLTRB(30, 100, 260, 275), (b) {
      _ground(b, const Offset(150, 264), 170);
      for (final x in const [126.0, 166.0]) {
        b.stroke(Shapes.curve([Offset(x, 226), Offset(x, 254)]), bill, width: 6);
        b.shape(Shapes.blob([Offset(x - 14, 262), Offset(x + 18, 262), Offset(x + 2, 250)], tension: 0.4), bill, lineWidth: 1.4, blotches: 0);
      }
      b.shape(Shapes.blob(const [Offset(58, 170), Offset(110, 138), Offset(200, 130), Offset(244, 166), Offset(220, 222), Offset(140, 236), Offset(80, 212)]), white);
      b.shape(Shapes.blob(const [Offset(110, 170), Offset(170, 156), Offset(196, 182), Offset(150, 206), Offset(110, 196)]), white.shade(0.06));
    }),
    PartSpec('head', const Rect.fromLTRB(150, 5, 285, 175), (b) {
      b.shape(Shapes.circle(const Offset(212, 86), 46), white);
      b.shape(Shapes.blob(const [Offset(240, 98), Offset(282, 102), Offset(278, 118), Offset(240, 116)], tension: 0.5), bill);
      // A daisy tucked behind her head.
      for (var i = 0; i < 8; i++) {
        final a = i / 8 * math.pi * 2;
        b.shape(Shapes.leaf(const Offset(180, 48), const Offset(180, 48) + Offset(math.cos(a), math.sin(a)) * 20, 9), Palette.cream, lineWidth: 1, blotches: 0, bloom: false);
      }
      b.dot(const Offset(180, 48), 6, Palette.sunflower);
      b.blush(const Offset(228, 112), 9);
    }, pivot: const Offset(196, 130)),
    ..._face(left: const Offset(206, 78), right: const Offset(234, 76), r: 6.5, mouth: const Offset(262, 112), mouthW: 0.1),
  ], poses: _poses);
}

// -------------------------------------------------------------------- horse

RigBuild _horse() {
  const coat = Palette.barn;
  const mane = Color(0xFFF6E3C2);
  const size = Size(420, 400);
  return buildRig('animal/horse', size, [
    PartSpec('tail', const Rect.fromLTRB(10, 130, 110, 320), (b) {
      b.shape(Shapes.blob(const [Offset(86, 150), Offset(50, 180), Offset(30, 260), Offset(46, 300), Offset(62, 250), Offset(90, 180)], tension: 0.7), mane);
    }, pivot: const Offset(88, 155)),
    PartSpec('body', const Rect.fromLTRB(50, 120, 330, 395), (b) {
      _ground(b, const Offset(190, 384), 240);
      for (final x in const [108.0, 250.0]) {
        _leg(b, x, 220, 376, 26, coat.shade(0.1), hoof: mane.shade(0.2));
      }
      b.shape(Shapes.blob(const [Offset(80, 200), Offset(110, 155), Offset(200, 145), Offset(290, 160), Offset(316, 210), Offset(280, 256), Offset(190, 262), Offset(100, 250)]), coat);
      for (final x in const [140.0, 220.0]) {
        _leg(b, x, 230, 384, 28, coat, hoof: mane.shade(0.2));
      }
    }),
    PartSpec('head', const Rect.fromLTRB(230, 10, 415, 250), (b) {
      // Neck + head as one rounded shape so the head can nod.
      b.shape(Shapes.blob(const [Offset(250, 220), Offset(262, 120), Offset(300, 60), Offset(350, 56), Offset(400, 130), Offset(392, 170), Offset(350, 160), Offset(316, 230)], tension: 0.9), coat);
      b.shape(Shapes.oval(const Offset(378, 150), 62, 46), coat.tint(0.35));
      b.dot(const Offset(372, 150), 4, coat.shade(0.5));
      b.dot(const Offset(392, 146), 4, coat.shade(0.5));
      b.shape(Shapes.leaf(const Offset(318, 64), const Offset(306, 22), 22), coat.shade(0.05));
      b.shape(Shapes.leaf(const Offset(340, 64), const Offset(350, 24), 22), coat);
      // Star blaze.
      b.shape(Shapes.star(const Offset(340, 84), 11, 5), Palette.cream, lineWidth: 1, blotches: 0, bloom: false);
      // Cream mane.
      for (var i = 0; i < 5; i++) {
        final p = Offset(300 - i * 12.0, 70 + i * 30.0);
        b.shape(Shapes.leaf(p, p + const Offset(-36, 14), 26, bend: 0.1), mane);
      }
      b.blush(const Offset(344, 124), 10);
    }, pivot: const Offset(280, 220)),
    ..._face(left: const Offset(330, 102), right: const Offset(362, 100), r: 7, mouth: const Offset(380, 166), mouthW: 18),
    PartSpec('decoration', const Rect.fromLTRB(270, 40, 330, 100), (b) {}),
    PartSpec('decoration', const Rect.fromLTRB(270, 40, 330, 100), (b) {
      for (final s in const [-1.0, 1.0]) {
        b.shape(Shapes.blob([const Offset(300, 70), Offset(300 + s * 22, 54), Offset(300 + s * 24, 82)], tension: 0.5), Palette.lavender, lineWidth: 1.4);
      }
      b.dot(const Offset(300, 70), 7, Palette.lavender.shade(0.2));
    }, variant: 'ribbon'),
  ], poses: {..._poses, 'decorated': {'decoration': 'ribbon', 'eyes': 'happy'}});
}

// ------------------------------------------------------------ pond and bees

List<ArtAsset> _pondAndBees() => [
      for (final (id, color) in const [('a', Color(0xFFF2A14A)), ('b', Color(0xFFF7EEDF)), ('c', Color(0xFFE5654F))])
        ArtAsset('animal/fish/koi_$id', const Size(160, 90), (b, s) {
          final body = Shapes.blob(const [Offset(30, 45), Offset(70, 22), Offset(112, 34), Offset(120, 45), Offset(112, 56), Offset(70, 68)]);
          b.shape(Shapes.blob(const [Offset(112, 45), Offset(152, 18), Offset(140, 45), Offset(152, 72)], tension: 0.5), color.shade(0.05));
          b.shape(body, color);
          if (id == 'b') {
            b.shape(Shapes.puffy(const Offset(76, 40), 16, 12, bumps: 4), Palette.carrot, outline: false, blotches: 0);
          }
          b.shape(Shapes.leaf(const Offset(70, 60), const Offset(84, 82), 16), color.shade(0.1), lineWidth: 1.2, blotches: 0);
          b.eye(const Offset(48, 40), 5);
          b.smile(const Offset(34, 50), 8);
        }, anchor: const Offset(0.5, 0.5)),
      ArtAsset('animal/bee', const Size(110, 100), (b, s) {
        for (final o in const [Offset(46, 30), Offset(66, 28)]) {
          b.canvas.drawOval(Rect.fromCenter(center: o, width: 30, height: 40), Paint()..color = Palette.sky.tint(0.6).op(0.8));
          b.pencil(Shapes.oval(o, 30, 40), Palette.sea, width: 1.4);
        }
        final body = Shapes.oval(const Offset(56, 60), 70, 50);
        b.shape(body, Palette.sunflower);
        b.canvas.save();
        b.canvas.clipPath(body);
        for (final x in const [50.0, 72.0]) {
          b.canvas.drawRect(Rect.fromLTWH(x - 5, 30, 10, 60), Paint()..color = Palette.charcoal.op(0.85));
        }
        b.canvas.restore();
        b.eye(const Offset(34, 56), 4.5);
        b.blush(const Offset(30, 66), 5);
        b.smile(const Offset(36, 68), 8);
      }, anchor: const Offset(0.5, 0.5)),
      for (final (v, fill) in const [('empty', 0.0), ('half', 0.5), ('full', 1.0)])
        ArtAsset('animal/hive/$v', const Size(200, 240), (b, s) {
          b.shadow(Rect.fromCenter(center: const Offset(100, 228), width: 150, height: 18));
          b.shape(Shapes.rrect(const Rect.fromLTRB(60, 196, 140, 230), 4), Palette.wood);
          for (var i = 0; i < 4; i++) {
            final y = 50.0 + i * 38;
            b.shape(Shapes.rrect(Rect.fromLTRB(36 + i * 2.0, y, 164 - i * 2.0, y + 44), 18), Palette.sunflower.shade(0.12));
          }
          b.shape(Shapes.blob(const [Offset(50, 56), Offset(100, 16), Offset(150, 56)], tension: 0.3), Palette.barn.tint(0.15));
          b.shape(Shapes.oval(const Offset(100, 176), 30, 18), Palette.charcoal);
          if (fill > 0) {
            for (var i = 0; i < (fill * 4).round(); i++) {
              b.shape(Shapes.drop(Offset(58 + i * 26.0, 108 + (i.isOdd ? 30 : 0)), 7), const Color(0xFFF0B640), lineWidth: 1.2, blotches: 0);
            }
          }
          if (fill == 1.0) {
            for (final o in const [Offset(30, 40), Offset(172, 70)]) {
              b.shape(Shapes.star(o, 12, 5, points: 4), Palette.sunflower.tint(0.3), lineWidth: 1, blotches: 0, bloom: false);
            }
          }
        }),
    ];
