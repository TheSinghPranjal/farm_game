import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../rig_builder.dart';
import '../shapes.dart';
import 'produce.dart';

/// The Little Farmer avatar (paper-doll rig with tintable neutral parts) and
/// the original NPC cast (ASSET_BIBLE.md §6).
///
/// Tintable slots (skin, hair, shirt, overalls, boots) are painted in a
/// near-white neutral and coloured at runtime with a modulate colour filter.
const _neutral = Color(0xFFF7F4EF);

/// Customization options (AvatarLook values) and their colours.
abstract final class AvatarOptions {
  static const skinTones = {
    'skin1': 0xFFF6D3B8, 'skin2': 0xFFEFC09A, 'skin3': 0xFFD9A27A,
    'skin4': 0xFFB97F58, 'skin5': 0xFF915F40, 'skin6': 0xFF6B4530,
  };
  static const hairStyles = ['short', 'bob', 'curly', 'pigtails', 'ponytail', 'spiky'];
  static const hairColors = {
    'brown': 0xFF8A5A3C, 'black': 0xFF4A3B34, 'blonde': 0xFFE8C46A,
    'red': 0xFFC8643C, 'darkbrown': 0xFF5E3D2A,
  };
  static const hats = ['none', 'straw', 'cap', 'sunhat', 'bandana', 'flower_crown'];
  static const shirts = ['check', 'stripes', 'dots', 'plain', 'flowers', 'star'];
  static const shirtColors = {
    'green': 0xFF8DBF7E, 'yellow': 0xFFF2D06B, 'pink': 0xFFF0A6A6,
    'blue': 0xFF8EC3DE, 'white': 0xFFF7F1E6, 'lavender': 0xFFC0AEDC,
  };
  static const overallColors = {
    'blue': 0xFF7FA8D1, 'denim': 0xFF6683A8, 'red': 0xFFD9705F,
    'green': 0xFF6E9E6A, 'yellow': 0xFFE8BE58,
  };
  static const bootColors = {
    'red': 0xFFD9705F, 'yellow': 0xFFF0C750, 'green': 0xFF6E9E6A,
    'blue': 0xFF6F9CC8, 'brown': 0xFF8E6748,
  };
  static const accessories = ['none', 'scarf', 'glasses', 'backpack', 'flower'];
}

final RigBuild _farmer = _buildFarmer();
final List<RigBuild> _npcs = [_grandpa(), _panda(), _hedgehog(), _fox(), _mole(), _bunny(), _goose(), _turtle()];

List<ArtAsset> characterArt() => [..._farmer.assets, for (final n in _npcs) ...n.assets];
List<RigDef> characterRigs() => [_farmer.rig, for (final n in _npcs) n.rig];

// --------------------------------------------------------------- farmer

String _hex(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

RigBuild _buildFarmer() {
  const size = Size(260, 430);
  const head = Offset(130, 140);
  final defaultLook = {
    'hair_back': 'short@${_hex(AvatarOptions.hairColors['brown']!)}',
    'arm_l': 'default@${_hex(AvatarOptions.skinTones['skin2']!)}',
    'arm_r': 'default@${_hex(AvatarOptions.skinTones['skin2']!)}',
    'boots': 'default@${_hex(AvatarOptions.bootColors['red']!)}',
    'shirt': 'check@${_hex(AvatarOptions.shirtColors['green']!)}',
    'overalls': 'default@${_hex(AvatarOptions.overallColors['blue']!)}',
    'head': 'default@${_hex(AvatarOptions.skinTones['skin2']!)}',
    'hair': 'short@${_hex(AvatarOptions.hairColors['brown']!)}',
    'hat': 'straw',
    'accessory': 'none',
  };
  return buildRig('character/farmer', size, [
    // Hair behind the head (only long styles draw here).
    for (final style in AvatarOptions.hairStyles)
      PartSpec('hair_back', const Rect.fromLTRB(20, 40, 240, 290), (b) => _hairBack(b, style, head), variant: style),
    PartSpec('arm_l', const Rect.fromLTRB(30, 215, 100, 340), (b) {
      b.shape(Shapes.rrect(const Rect.fromLTRB(50, 228, 82, 318), 16), _neutral);
      b.shape(Shapes.circle(const Offset(62, 318), 17), _neutral);
    }, pivot: const Offset(78, 236)),
    PartSpec('arm_r', const Rect.fromLTRB(160, 215, 230, 340), (b) {
      b.shape(Shapes.rrect(const Rect.fromLTRB(178, 228, 210, 318), 16), _neutral);
      b.shape(Shapes.circle(const Offset(198, 318), 17), _neutral);
    }, pivot: const Offset(182, 236)),
    PartSpec('boots', const Rect.fromLTRB(60, 370, 205, 425), (b) {
      b.shadow(const Rect.fromLTRB(60, 404, 200, 424));
      for (final x in const [102.0, 158.0]) {
        b.shape(Shapes.blob([Offset(x - 26, 412), Offset(x - 22, 378), Offset(x + 18, 378), Offset(x + 30, 400), Offset(x + 30, 414)], tension: 0.5), _neutral);
      }
    }),
    for (final pattern in AvatarOptions.shirts)
      PartSpec('shirt', const Rect.fromLTRB(55, 205, 205, 330), (b) => _shirt(b, pattern), variant: pattern),
    PartSpec('overalls', const Rect.fromLTRB(70, 235, 190, 392), (b) {
      final o = _neutral.shade(0.02);
      for (final x in const [102.0, 158.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x - 24, 320, x + 24, 390), 12), o);
      }
      b.shape(Shapes.blob(const [Offset(78, 300), Offset(182, 300), Offset(186, 340), Offset(130, 352), Offset(74, 340)], tension: 0.4), o);
      b.shape(Shapes.rrect(const Rect.fromLTRB(96, 250, 164, 312), 12), o);
      b.line(const Offset(100, 254), const Offset(86, 222), o.pencil, width: 5);
      b.line(const Offset(160, 254), const Offset(174, 222), o.pencil, width: 5);
      for (final x in const [104.0, 156.0]) {
        b.dot(Offset(x, 260), 5, Palette.sunflower);
      }
      b.shape(Shapes.rrect(const Rect.fromLTRB(114, 270, 146, 296), 5), o.shade(0.04), lineWidth: 1.4, blotches: 0);
    }),
    PartSpec('head', const Rect.fromLTRB(40, 50, 220, 235), (b) {
      b.shape(Shapes.circle(const Offset(54, 148), 16), _neutral);
      b.shape(Shapes.circle(const Offset(206, 148), 16), _neutral);
      b.shape(Shapes.blob([head + const Offset(-80, 0), head + const Offset(-60, -62), head + const Offset(0, -82), head + const Offset(60, -62), head + const Offset(80, 0), head + const Offset(56, 64), head + const Offset(0, 84), head + const Offset(-56, 64)]), _neutral);
      b.shape(Shapes.rrect(const Rect.fromLTRB(112, 210, 148, 232), 8), _neutral); // neck
    }, pivot: const Offset(130, 220)),
    PartSpec('cheeks', const Rect.fromLTRB(70, 150, 190, 200), (b) {
      b.blush(const Offset(92, 172), 15);
      b.blush(const Offset(168, 172), 15);
    }),
    PartSpec('eyes', const Rect.fromLTRB(80, 120, 180, 175), (b) {
      b.eye(const Offset(104, 148), 9);
      b.eye(const Offset(156, 148), 9);
    }),
    PartSpec('eyes', const Rect.fromLTRB(80, 120, 180, 175), (b) {
      b.happyEye(const Offset(104, 148), 10);
      b.happyEye(const Offset(156, 148), 10);
    }, variant: 'happy'),
    PartSpec('eyes', const Rect.fromLTRB(80, 120, 180, 175), (b) {
      b.closedEye(const Offset(104, 148), 10);
      b.closedEye(const Offset(156, 148), 10);
    }, variant: 'closed'),
    PartSpec('mouth', const Rect.fromLTRB(105, 168, 155, 205), (b) => b.smile(const Offset(130, 180), 26)),
    PartSpec('mouth', const Rect.fromLTRB(105, 168, 155, 205), (b) {
      final p = Path()
        ..moveTo(116, 178)
        ..quadraticBezierTo(130, 204, 144, 178)
        ..close();
      b.shape(p, const Color(0xFFD9707A), line: Palette.ink, lineWidth: 1.6, blotches: 0, bloom: false);
    }, variant: 'open'),
    for (final style in AvatarOptions.hairStyles)
      PartSpec('hair', const Rect.fromLTRB(30, 30, 230, 200), (b) => _hairFront(b, style, head), variant: style),
    for (final hat in AvatarOptions.hats)
      PartSpec('hat', const Rect.fromLTRB(10, 0, 250, 140), (b) => _hat(b, hat), variant: hat),
    for (final acc in AvatarOptions.accessories)
      PartSpec('accessory', const Rect.fromLTRB(40, 110, 220, 330), (b) => _accessory(b, acc), variant: acc),
  ], poses: {
    'idle': defaultLook,
    'happy': {...defaultLook, 'eyes': 'happy', 'mouth': 'open'},
  });
}

void _hairBack(Brush b, String style, Offset head) {
  switch (style) {
    case 'bob':
      b.shape(Shapes.blob([head + const Offset(-92, -10), head + const Offset(0, -95), head + const Offset(92, -10), head + const Offset(86, 70), head + const Offset(-86, 70)]), _neutral.shade(0.05));
    case 'pigtails':
      for (final s in const [-1.0, 1.0]) {
        b.shape(Shapes.puffy(head + Offset(s * 100, 40), 28, 44, bumps: 5, bumpiness: 0.2), _neutral.shade(0.05));
      }
    case 'ponytail':
      b.shape(Shapes.blob([head + const Offset(60, -40), head + const Offset(108, 10), head + const Offset(96, 110), head + const Offset(70, 40)], tension: 0.8), _neutral.shade(0.05));
    case 'curly':
      b.shape(Shapes.puffy(head + const Offset(0, 0), 100, 96, bumps: 12, bumpiness: 0.12), _neutral.shade(0.05));
    default:
      break;
  }
}

void _hairFront(Brush b, String style, Offset head) {
  final c = _neutral.shade(0.03);
  switch (style) {
    case 'curly':
      for (var i = 0; i < 7; i++) {
        final a = math.pi + 0.25 + i * 0.45;
        b.shape(Shapes.circle(head + Offset(math.cos(a) * 66, math.sin(a) * 60 - 6), 24), c, lineWidth: 1.6, blotches: 0.2);
      }
    case 'spiky':
      final pts = <Offset>[];
      for (var i = 0; i <= 8; i++) {
        final a = math.pi + i / 8 * math.pi;
        final r = i.isEven ? 84.0 : 104.0;
        pts.add(head + Offset(math.cos(a) * r, math.sin(a) * r * 0.9 - 8));
      }
      pts.add(head + const Offset(60, -30));
      pts.add(head + const Offset(-60, -30));
      b.shape(Shapes.blob(pts, tension: 0.35), c);
    default:
      // Rounded cap of hair with a soft fringe (short, bob, pigtails, ponytail).
      b.shape(Shapes.blob([
        head + const Offset(-84, 10), head + const Offset(-70, -60), head + const Offset(0, -90),
        head + const Offset(70, -60), head + const Offset(84, 10), head + const Offset(60, -26),
        head + const Offset(20, -40), head + const Offset(-20, -28), head + const Offset(-60, -30),
      ]), c);
      if (style == 'pigtails') {
        for (final s in const [-1.0, 1.0]) {
          b.dot(head + Offset(s * 82, 10), 8, Palette.barn);
        }
      }
  }
}

void _shirt(Brush b, String pattern) {
  final torso = Shapes.blob(const [Offset(70, 250), Offset(88, 222), Offset(130, 214), Offset(172, 222), Offset(190, 250), Offset(186, 322), Offset(74, 322)], tension: 0.6);
  for (final s in const [-1.0, 1.0]) {
    b.shape(Shapes.puffy(Offset(130 + s * 58, 240), 26, 22, bumps: 5, bumpiness: 0.1), _neutral);
  }
  b.shape(torso, _neutral);
  final ink = _neutral.shade(0.28);
  b.canvas.save();
  b.canvas.clipPath(torso);
  switch (pattern) {
    case 'check':
      for (var x = 60.0; x < 200; x += 20) {
        b.canvas.drawRect(Rect.fromLTWH(x, 200, 8, 130), Paint()..color = ink.op(0.35));
      }
      for (var y = 210.0; y < 330; y += 20) {
        b.canvas.drawRect(Rect.fromLTWH(60, y, 140, 8), Paint()..color = ink.op(0.35));
      }
    case 'stripes':
      for (var y = 220.0; y < 330; y += 18) {
        b.canvas.drawRect(Rect.fromLTWH(60, y, 140, 8), Paint()..color = ink.op(0.45));
      }
    case 'dots':
      for (var y = 226.0; y < 330; y += 20) {
        for (var x = 76.0 + (y % 40 == 6 ? 10 : 0); x < 190; x += 22) {
          b.dot(Offset(x, y), 4, ink, opacity: 0.5);
        }
      }
    case 'flowers':
      for (final o in const [Offset(86, 236), Offset(124, 228), Offset(168, 240), Offset(100, 290), Offset(160, 296)]) {
        for (var i = 0; i < 5; i++) {
          final a = i / 5 * math.pi * 2;
          b.dot(o + Offset(math.cos(a), math.sin(a)) * 5, 4, ink, opacity: 0.45);
        }
      }
    case 'star':
      b.shape(Shapes.star(const Offset(130, 236), 16, 8), Palette.sunflower, lineWidth: 1.2, blotches: 0, bloom: false);
  }
  b.canvas.restore();
  // Collar.
  for (final s in const [-1.0, 1.0]) {
    b.shape(Shapes.triangle(Offset(130 + s * 2, 216), Offset(130 + s * 28, 214), Offset(130 + s * 18, 232)), _neutral.tint(0.5), lineWidth: 1.4, blotches: 0);
  }
}

void _hat(Brush b, String hat) {
  switch (hat) {
    case 'straw':
      b.shape(Shapes.oval(const Offset(130, 92), 236, 50), Palette.sunflower.tint(0.15));
      b.shape(Shapes.blob(const [Offset(72, 92), Offset(84, 40), Offset(130, 28), Offset(176, 40), Offset(188, 92)], tension: 0.6), Palette.sunflower.tint(0.1));
      b.shape(Shapes.rrect(const Rect.fromLTRB(76, 70, 184, 86), 6), Palette.barn, lineWidth: 1.4);
      b.hatch(Shapes.oval(const Offset(130, 92), 236, 50), Palette.sunflower.shade(0.4), spacing: 9, opacity: 0.2);
    case 'cap':
      b.shape(Shapes.blob(const [Offset(150, 88), Offset(236, 86), Offset(226, 102), Offset(150, 102)], tension: 0.4), Palette.sea.shade(0.1));
      b.shape(Shapes.blob(const [Offset(56, 96), Offset(70, 48), Offset(130, 30), Offset(190, 48), Offset(204, 96)], tension: 0.6), Palette.sea);
      b.dot(const Offset(130, 34), 7, Palette.sea.shade(0.2));
    case 'sunhat':
      b.shape(Shapes.oval(const Offset(130, 94), 250, 62), Palette.pink.tint(0.2));
      b.shape(Shapes.blob(const [Offset(74, 94), Offset(86, 46), Offset(130, 34), Offset(174, 46), Offset(186, 94)], tension: 0.6), Palette.pink.tint(0.25));
      paintFlowerHead(b, const Offset(176, 64), 18, 'daisy');
    case 'bandana':
      b.shape(Shapes.blob(const [Offset(52, 104), Offset(70, 56), Offset(130, 40), Offset(190, 56), Offset(208, 104), Offset(130, 84)], tension: 0.6), Palette.apple);
      for (final o in const [Offset(100, 66), Offset(140, 60), Offset(170, 78), Offset(80, 88)]) {
        b.dot(o, 4, Palette.cream, opacity: 0.9);
      }
      b.shape(Shapes.triangle(const Offset(204, 96), const Offset(240, 100), const Offset(214, 124)), Palette.apple);
    case 'flower_crown':
      final heads = ['daisy', 'tulip', 'rose', 'daisy', 'poppy', 'daisy'];
      for (var i = 0; i < heads.length; i++) {
        final a = math.pi + 0.35 + i * 0.48;
        paintFlowerHead(b, const Offset(130, 150) + Offset(math.cos(a) * 84, math.sin(a) * 84), 16, heads[i]);
      }
    default:
      break;
  }
}

void _accessory(Brush b, String acc) {
  switch (acc) {
    case 'scarf':
      b.shape(Shapes.rrect(const Rect.fromLTRB(84, 206, 176, 230), 12), Palette.lavender);
      b.shape(Shapes.rrect(const Rect.fromLTRB(146, 216, 170, 276), 8), Palette.lavender.shade(0.06));
    case 'glasses':
      for (final x in const [104.0, 156.0]) {
        b.pencil(Shapes.circle(Offset(x, 148), 20), Palette.barn.shade(0.2), width: 3);
      }
      b.line(const Offset(124, 146), const Offset(136, 146), Palette.barn.shade(0.2), width: 3);
    case 'backpack':
      b.line(const Offset(88, 226), const Offset(84, 300), Palette.carrot.shade(0.2), width: 7);
      b.line(const Offset(172, 226), const Offset(176, 300), Palette.carrot.shade(0.2), width: 7);
    case 'flower':
      paintFlowerHead(b, const Offset(176, 268), 16, 'tulip');
    default:
      break;
  }
}

// ------------------------------------------------------------------ NPCs

List<PartSpec> _npcFace(Offset l, Offset r, double er, Offset m, double mw) => [
      PartSpec('eyes', Rect.fromPoints(l, r).inflate(er * 2.4), (b) {
        b.eye(l, er);
        b.eye(r, er);
      }),
      PartSpec('eyes', Rect.fromPoints(l, r).inflate(er * 2.4), (b) {
        b.happyEye(l, er);
        b.happyEye(r, er);
      }, variant: 'happy'),
      PartSpec('mouth', Rect.fromCenter(center: m + Offset(0, mw * 0.2), width: mw * 1.6, height: mw * 1.3), (b) => b.smile(m, mw)),
      PartSpec('mouth', Rect.fromCenter(center: m + Offset(0, mw * 0.2), width: mw * 1.6, height: mw * 1.3), (b) {
        final p = Path()
          ..moveTo(m.dx - mw / 2, m.dy)
          ..quadraticBezierTo(m.dx, m.dy + mw * 0.9, m.dx + mw / 2, m.dy)
          ..close();
        b.shape(p, const Color(0xFFD9707A), line: Palette.ink, lineWidth: 1.5, blotches: 0, bloom: false);
      }, variant: 'open'),
    ];

const _npcPoses = {
  'idle': <String, String>{},
  'happy': {'eyes': 'happy', 'mouth': 'open'},
};

RigBuild _grandpa() {
  const skin = Color(0xFFF1C7A5);
  const cardigan = Color(0xFFA9805C);
  return buildRig('character/grandpa', const Size(260, 460), [
    PartSpec('body', const Rect.fromLTRB(20, 190, 250, 458), (b) {
      b.shadow(const Rect.fromLTRB(50, 430, 210, 456));
      for (final x in const [104.0, 156.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x - 24, 340, x + 24, 438), 12), Palette.woodLight);
        b.shape(Shapes.oval(Offset(x + 4, 440), 60, 22), Palette.woodDark);
      }
      b.shape(Shapes.blob(const [Offset(66, 240), Offset(100, 206), Offset(160, 206), Offset(194, 240), Offset(200, 360), Offset(60, 360)], tension: 0.6), cardigan);
      b.shape(Shapes.rrect(const Rect.fromLTRB(118, 212, 142, 356), 6), Palette.cream.shade(0.05), lineWidth: 1.4);
      for (final y in const [250.0, 290.0, 330.0]) {
        b.dot(Offset(130, y), 5, Palette.woodDark);
      }
      for (final x in const [56.0, 204.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x - 18, 234, x + 18, 340), 16), cardigan.shade(0.05));
        b.shape(Shapes.circle(Offset(x, 344), 16), skin);
      }
      b.shape(Shapes.oval(const Offset(56, 296), 30, 22), cardigan.shade(0.2), lineWidth: 1.2, blotches: 0);
    }),
    PartSpec('head', const Rect.fromLTRB(40, 20, 220, 230), (b) {
      b.shape(Shapes.circle(const Offset(130, 128), 82), skin);
      b.shape(Shapes.puffy(const Offset(58, 118), 22, 36, bumps: 4), Palette.cream);
      b.shape(Shapes.puffy(const Offset(202, 118), 22, 36, bumps: 4), Palette.cream);
      b.shape(Shapes.blob(const [Offset(62, 82), Offset(130, 40), Offset(198, 82), Offset(176, 70), Offset(130, 60), Offset(84, 70)]), Palette.stone.tint(0.3));
      // Moustache and round nose.
      b.shape(Shapes.circle(const Offset(130, 150), 14), skin.shade(0.08));
      for (final s in const [-1.0, 1.0]) {
        b.shape(Shapes.blob([const Offset(130, 164), Offset(130 + s * 40, 158), Offset(130 + s * 46, 176), Offset(130 + s * 10, 176)], tension: 0.6), Palette.cream);
      }
      for (final x in const [100.0, 160.0]) {
        b.pencil(Shapes.circle(Offset(x, 124), 20), Palette.woodDark, width: 3);
      }
      b.blush(const Offset(86, 160), 12);
      b.blush(const Offset(174, 160), 12);
    }, pivot: const Offset(130, 210)),
    ..._npcFace(const Offset(100, 124), const Offset(160, 124), 7, const Offset(130, 190), 20),
  ], poses: _npcPoses);
}

RigBuild _panda() {
  const coat = Color(0xFF8DBF7E);
  return buildRig('character/little_panda', const Size(240, 320), [
    PartSpec('body', const Rect.fromLTRB(10, 150, 235, 318), (b) {
      b.shadow(const Rect.fromLTRB(50, 296, 190, 316));
      for (final x in const [92.0, 148.0]) {
        b.shape(Shapes.oval(Offset(x, 296), 46, 30), Palette.charcoal);
      }
      b.shape(Shapes.blob(const [Offset(60, 210), Offset(90, 170), Offset(150, 170), Offset(180, 210), Offset(186, 290), Offset(54, 290)], tension: 0.6), coat);
      for (final y in const [210.0, 240.0, 270.0]) {
        b.dot(Offset(120, y), 5, Palette.sunflower);
      }
      // Woven shopping basket on one arm.
      b.stroke(Shapes.curve(const [Offset(176, 230), Offset(200, 196), Offset(224, 230)]), Palette.woodDark, width: 4);
      b.shape(Shapes.rrect(const Rect.fromLTRB(170, 228, 232, 272), 10), Palette.woodLight);
      b.shape(Shapes.circle(const Offset(176, 222), 16), Palette.charcoal);
      b.shape(Shapes.circle(const Offset(62, 230), 16), Palette.charcoal);
    }),
    PartSpec('head', const Rect.fromLTRB(20, 0, 220, 200), (b) {
      for (final x in const [62.0, 178.0]) {
        b.shape(Shapes.circle(Offset(x, 40), 26), Palette.charcoal);
      }
      b.shape(Shapes.circle(const Offset(120, 104), 86), Palette.cream);
      // Raincoat hood rim.
      b.stroke(Shapes.curve(const [Offset(40, 150), Offset(50, 40), Offset(120, 14), Offset(190, 40), Offset(200, 150)]), coat, width: 12);
      for (final x in const [88.0, 152.0]) {
        b.shape(Shapes.oval(Offset(x, 104), 46, 56), Palette.charcoal);
      }
      b.shape(Shapes.oval(const Offset(120, 140), 22, 14), Palette.charcoal);
      b.blush(const Offset(70, 140), 12);
      b.blush(const Offset(170, 140), 12);
    }, pivot: const Offset(120, 180)),
    PartSpec('eyes', const Rect.fromLTRB(68, 88, 172, 124), (b) {
      for (final x in const [90.0, 150.0]) {
        b.dot(Offset(x, 106), 9, Palette.cream);
        b.dot(Offset(x + 1, 107), 5.5, Palette.ink);
      }
    }),
    PartSpec('eyes', const Rect.fromLTRB(68, 88, 172, 124), (b) {
      b.happyEye(const Offset(90, 108), 9);
      b.happyEye(const Offset(150, 108), 9);
      // Light arcs on dark eye patches.
    }, variant: 'happy'),
    PartSpec('mouth', const Rect.fromLTRB(100, 146, 140, 172), (b) => b.smile(const Offset(120, 154), 20)),
    PartSpec('mouth', const Rect.fromLTRB(100, 146, 140, 172), (b) {
      final p = Path()
        ..moveTo(110, 152)
        ..quadraticBezierTo(120, 170, 130, 152)
        ..close();
      b.shape(p, const Color(0xFFD9707A), line: Palette.ink, lineWidth: 1.5, blotches: 0, bloom: false);
    }, variant: 'open'),
  ], poses: _npcPoses);
}

RigBuild _hedgehog() {
  const face = Color(0xFFF3E1C6);
  const spines = Color(0xFF9C7656);
  return buildRig('character/mrs_hedgehog', const Size(260, 330), [
    PartSpec('body', const Rect.fromLTRB(10, 120, 250, 328), (b) {
      b.shadow(const Rect.fromLTRB(50, 306, 210, 326));
      final pts = <Offset>[];
      for (var i = 0; i <= 14; i++) {
        final a = math.pi * 0.85 + i / 14 * math.pi * 1.3;
        final r = i.isEven ? 110.0 : 124.0;
        pts.add(const Offset(130, 230) + Offset(math.cos(a) * r, math.sin(a) * r * 0.8));
      }
      b.shape(Shapes.blob(pts, tension: 0.4), spines);
      b.shape(Shapes.blob(const [Offset(70, 200), Offset(190, 200), Offset(196, 306), Offset(64, 306)], tension: 0.5), face);
      // Strawberry-pattern apron.
      final apron = Shapes.rrect(const Rect.fromLTRB(84, 220, 176, 304), 14);
      b.shape(apron, Palette.pink.tint(0.4));
      for (final o in const [Offset(104, 246), Offset(150, 252), Offset(126, 282)]) {
        paintStrawberry(b, o, 10);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(20, 0, 240, 220), (b) {
      final spikes = <Offset>[];
      for (var i = 0; i <= 12; i++) {
        final a = math.pi * 0.75 + i / 12 * math.pi * 1.05;
        final r = i.isEven ? 96.0 : 118.0;
        spikes.add(const Offset(132, 128) + Offset(math.cos(a) * r, math.sin(a) * r * 0.95));
      }
      spikes.add(const Offset(150, 150));
      b.shape(Shapes.blob(spikes, tension: 0.35), spines);
      b.shape(Shapes.blob(const [Offset(76, 130), Offset(104, 84), Offset(156, 70), Offset(200, 98), Offset(214, 132), Offset(172, 188), Offset(100, 188)]), face);
      b.dot(const Offset(214, 130), 9, Palette.ink);
      for (final x in const [116.0, 168.0]) {
        b.pencil(Shapes.circle(Offset(x, 112), 19), Palette.sea.shade(0.3), width: 2.6);
      }
      b.stroke(Shapes.curve(const [Offset(98, 120), Offset(80, 170), Offset(100, 200)]), Palette.sunflower.shade(0.2), width: 1.6);
      b.blush(const Offset(100, 150), 11);
      b.blush(const Offset(184, 150), 11);
    }, pivot: const Offset(130, 200)),
    ..._npcFace(const Offset(116, 112), const Offset(168, 112), 6.5, const Offset(150, 162), 20),
  ], poses: _npcPoses);
}

RigBuild _fox() {
  const fur = Color(0xFFE8955A);
  return buildRig('character/mr_fox', const Size(260, 400), [
    PartSpec('body', const Rect.fromLTRB(0, 180, 255, 398), (b) {
      b.shadow(const Rect.fromLTRB(50, 376, 210, 396));
      b.shape(Shapes.blob(const [Offset(60, 300), Offset(10, 250), Offset(30, 330), Offset(70, 350)], tension: 0.7), fur); // tail
      b.shape(Shapes.blob(const [Offset(14, 254), Offset(26, 236), Offset(40, 262)], tension: 0.6), Palette.cream);
      for (final x in const [104.0, 156.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(x - 18, 320, x + 18, 384), 10), fur.shade(0.08));
        b.shape(Shapes.oval(Offset(x + 4, 384), 44, 18), Palette.charcoal);
      }
      b.shape(Shapes.blob(const [Offset(72, 230), Offset(104, 200), Offset(156, 200), Offset(188, 230), Offset(192, 330), Offset(68, 330)], tension: 0.6), Palette.cream.shade(0.03));
      // Waistcoat.
      b.shape(Shapes.blob(const [Offset(70, 232), Offset(110, 204), Offset(130, 300), Offset(150, 204), Offset(190, 232), Offset(192, 330), Offset(68, 330)], tension: 0.3), Palette.leaf.shade(0.1));
      for (final y in const [260.0, 296.0]) {
        b.dot(Offset(128, y), 4.5, Palette.sunflower);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(20, 0, 240, 230), (b) {
      for (final s in const [-1.0, 1.0]) {
        b.shape(Shapes.triangle(Offset(130 + s * 34, 74), Offset(130 + s * 70, 30), Offset(130 + s * 82, 104)), fur.shade(0.06));
      }
      b.shape(Shapes.blob(const [Offset(50, 120), Offset(90, 70), Offset(170, 70), Offset(210, 120), Offset(130, 200)], tension: 0.7), fur);
      b.shape(Shapes.blob(const [Offset(74, 136), Offset(130, 196), Offset(186, 136), Offset(130, 160)], tension: 0.6), Palette.cream);
      b.dot(const Offset(130, 190), 9, Palette.ink);
      // Sun hat.
      b.shape(Shapes.oval(const Offset(130, 70), 220, 40), Palette.sunflower.tint(0.2));
      b.shape(Shapes.blob(const [Offset(84, 70), Offset(96, 26), Offset(164, 26), Offset(176, 70)], tension: 0.6), Palette.sunflower.tint(0.15));
      b.shape(Shapes.rrect(const Rect.fromLTRB(88, 52, 172, 66), 5), Palette.sea, lineWidth: 1.4);
      b.blush(const Offset(90, 144), 10);
      b.blush(const Offset(170, 144), 10);
    }, pivot: const Offset(130, 200)),
    ..._npcFace(const Offset(106, 116), const Offset(154, 116), 7, const Offset(130, 206), 0.1),
  ], poses: _npcPoses);
}

RigBuild _mole() {
  const fur = Color(0xFF7D6B63);
  return buildRig('character/pip_mole', const Size(240, 260), [
    PartSpec('body', const Rect.fromLTRB(0, 120, 240, 258), (b) {
      b.shape(Shapes.blob(const [Offset(10, 250), Offset(40, 200), Offset(120, 186), Offset(200, 200), Offset(232, 250)], tension: 0.5), Palette.soil);
      for (final o in const [Offset(40, 226), Offset(190, 222), Offset(120, 240)]) {
        b.shape(Shapes.oval(o, 22, 12), Palette.soil.shade(0.15), lineWidth: 1, blotches: 0);
      }
      // Big pink hands resting on the soil.
      for (final x in const [70.0, 170.0]) {
        b.shape(Shapes.puffy(Offset(x, 196), 30, 22, bumps: 4, bumpiness: 0.3), Palette.pink);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(30, 0, 210, 200), (b) {
      b.shape(Shapes.blob(const [Offset(50, 190), Offset(50, 90), Offset(120, 40), Offset(190, 90), Offset(190, 190)], tension: 0.7), fur);
      b.shape(Shapes.oval(const Offset(120, 140), 44, 32), Palette.pink.shade(0.05));
      // Miner hat with a flower instead of a lamp.
      b.shape(Shapes.blob(const [Offset(60, 70), Offset(80, 28), Offset(160, 28), Offset(180, 70)], tension: 0.6), Palette.sunflower);
      b.shape(Shapes.rrect(const Rect.fromLTRB(52, 62, 188, 78), 6), Palette.sunflower.shade(0.1));
      paintFlowerHead(b, const Offset(120, 34), 18, 'daisy');
      b.blush(const Offset(76, 130), 10);
      b.blush(const Offset(164, 130), 10);
    }, pivot: const Offset(120, 190)),
    ..._npcFace(const Offset(98, 104), const Offset(142, 104), 6, const Offset(120, 166), 18),
  ], poses: _npcPoses);
}

RigBuild _bunny() {
  return buildRig('character/bunny_bea', const Size(240, 360), [
    PartSpec('body', const Rect.fromLTRB(20, 170, 220, 358), (b) {
      b.shadow(const Rect.fromLTRB(50, 336, 190, 356));
      for (final x in const [94.0, 146.0]) {
        b.shape(Shapes.oval(Offset(x, 336), 48, 26), Palette.cream);
      }
      b.shape(Shapes.blob(const [Offset(80, 200), Offset(160, 200), Offset(200, 330), Offset(40, 330)], tension: 0.4), Palette.lavender);
      b.shape(Shapes.rrect(const Rect.fromLTRB(70, 280, 170, 296), 6), Palette.lavender.shade(0.15), lineWidth: 1.2, blotches: 0);
      for (final x in const [56.0, 184.0]) {
        b.shape(Shapes.circle(Offset(x, 262), 16), Palette.cream);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(30, 0, 210, 220), (b) {
      b.shape(Shapes.leaf(const Offset(96, 100), const Offset(80, 6), 40), Palette.cream);
      b.shape(Shapes.leaf(const Offset(144, 100), const Offset(170, 10), 40), Palette.cream);
      b.shape(Shapes.leaf(const Offset(96, 96), const Offset(86, 26), 16), Palette.pink, outline: false, blotches: 0);
      b.shape(Shapes.circle(const Offset(120, 140), 70), Palette.cream);
      b.shape(Shapes.heart(const Offset(120, 156), 7), Palette.pink.shade(0.1), lineWidth: 1.2, blotches: 0);
      b.blush(const Offset(76, 160), 11);
      b.blush(const Offset(164, 160), 11);
      paintFlowerHead(b, const Offset(160, 90), 16, 'tulip');
    }, pivot: const Offset(120, 200)),
    ..._npcFace(const Offset(96, 132), const Offset(144, 132), 7, const Offset(120, 174), 16),
  ], poses: _npcPoses);
}

RigBuild _goose() {
  return buildRig('character/granny_goose', const Size(260, 360), [
    PartSpec('body', const Rect.fromLTRB(10, 160, 250, 358), (b) {
      b.shadow(const Rect.fromLTRB(50, 336, 200, 356));
      for (final x in const [104.0, 144.0]) {
        b.shape(Shapes.blob([Offset(x - 16, 346), Offset(x + 20, 346), Offset(x + 2, 330)], tension: 0.4), Palette.carrot);
      }
      b.shape(Shapes.blob(const [Offset(40, 270), Offset(90, 200), Offset(180, 206), Offset(236, 260), Offset(200, 330), Offset(70, 330)], tension: 0.6), Palette.cream);
      // Knitted shawl.
      b.shape(Shapes.blob(const [Offset(70, 214), Offset(190, 214), Offset(130, 290)], tension: 0.3), Palette.barn.tint(0.25));
      for (var i = 0; i < 4; i++) {
        b.stroke(Shapes.curve([Offset(86 + i * 8.0, 222 + i * 14.0), Offset(174 - i * 8.0, 222 + i * 14.0)]), Palette.barn, width: 1.4, alpha: 0.6);
      }
    }),
    PartSpec('head', const Rect.fromLTRB(60, 0, 240, 240), (b) {
      b.shape(Shapes.rrect(const Rect.fromLTRB(112, 120, 148, 230), 18), Palette.cream);
      b.shape(Shapes.circle(const Offset(136, 96), 56), Palette.cream);
      b.shape(Shapes.blob(const [Offset(180, 100), Offset(230, 108), Offset(180, 122)], tension: 0.4), Palette.carrot);
      // Bonnet.
      b.shape(Shapes.blob(const [Offset(80, 110), Offset(86, 50), Offset(140, 30), Offset(186, 60), Offset(170, 80), Offset(110, 80)], tension: 0.6), Palette.lavender.tint(0.3));
      b.blush(const Offset(166, 120), 9);
    }, pivot: const Offset(130, 220)),
    ..._npcFace(const Offset(132, 96), const Offset(166, 94), 6, const Offset(204, 122), 0.1),
  ], poses: _npcPoses);
}

RigBuild _turtle() {
  const skin = Color(0xFFA9C97E);
  return buildRig('character/tiny_turtle', const Size(260, 220), [
    PartSpec('body', const Rect.fromLTRB(0, 60, 220, 218), (b) {
      b.shadow(const Rect.fromLTRB(30, 196, 200, 216));
      for (final x in const [56.0, 160.0]) {
        b.shape(Shapes.oval(Offset(x, 196), 40, 26), skin);
      }
      final shell = Shapes.blob(const [Offset(20, 180), Offset(40, 100), Offset(110, 66), Offset(180, 100), Offset(200, 180)], tension: 0.6);
      b.shape(shell, const Color(0xFF8FB07A));
      b.canvas.save();
      b.canvas.clipPath(shell);
      for (final o in const [Offset(110, 120), Offset(66, 150), Offset(154, 150)]) {
        final hex = [for (var k = 0; k < 6; k++) o + Offset(math.cos(k * math.pi / 3) * 26, math.sin(k * math.pi / 3) * 22)];
        b.shape(Shapes.polygon(hex), const Color(0xFF8FB07A).tint(0.2), lineWidth: 1.6, blotches: 0);
      }
      b.canvas.restore();
      b.shape(Shapes.rrect(const Rect.fromLTRB(14, 172, 206, 190), 8), const Color(0xFFE6D3A0));
      // Little backpack.
      b.shape(Shapes.rrect(const Rect.fromLTRB(80, 60, 140, 100), 10), Palette.carrot);
    }),
    PartSpec('head', const Rect.fromLTRB(170, 70, 258, 190), (b) {
      b.shape(Shapes.circle(const Offset(212, 130), 42), skin);
      b.blush(const Offset(232, 148), 8);
    }, pivot: const Offset(190, 160)),
    ..._npcFace(const Offset(204, 120), const Offset(230, 118), 5.5, const Offset(222, 148), 14),
  ], poses: _npcPoses);
}
