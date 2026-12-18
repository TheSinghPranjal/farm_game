import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';
import 'products.dart';

/// Workshop station props and market props
/// (PRODUCT_PROCESSING_SPECIFICATION.md §3, MARKET_ORDER_SPECIFICATION.md §5).
List<ArtAsset> propArt() => [
      ..._workshopProps(),
      ..._marketProps(),
    ];

const _s = Size(260, 260);
const _g = Offset(130, 240);

ArtAsset _p(String id, void Function(Brush b) paint, {Size size = _s}) =>
    ArtAsset(id, size, (b, s) => paint(b));

void _shadow(Brush b, double w) => b.shadow(Rect.fromCenter(center: _g, width: w, height: 22));

const _steel = Color(0xFFC9D3D6);

List<ArtAsset> _workshopProps() => [
      _p('prop/workshop/wash_basin', (b) {
        _shadow(b, 220);
        b.shape(Shapes.blob(const [Offset(20, 140), Offset(240, 140), Offset(210, 232), Offset(50, 232)], tension: 0.4), Palette.wood);
        b.shape(Shapes.oval(const Offset(130, 140), 220, 50), Palette.water, line: Palette.woodDark, lineWidth: 2);
        for (final o in const [Offset(90, 136), Offset(160, 142)]) {
          b.stroke(Shapes.curve([o + const Offset(-20, 0), o, o + const Offset(20, 0)]), Palette.cream, width: 2, alpha: 0.7);
        }
        // Pump tap.
        b.shape(Shapes.rrect(const Rect.fromLTRB(206, 40, 226, 130), 6), Palette.sea.shade(0.1));
        b.shape(Shapes.rrect(const Rect.fromLTRB(160, 40, 226, 58), 6), Palette.sea.shade(0.1));
      }),
      _p('prop/workshop/pot', (b) => _pot(b, bubbling: false)),
      _p('prop/workshop/pot_bubbling', (b) => _pot(b, bubbling: true)),
      _p('prop/workshop/juicer', (b) => _juicer(b, pressed: false)),
      _p('prop/workshop/juicer_pressed', (b) => _juicer(b, pressed: true)),
      _p('prop/workshop/bottler', (b) {
        _shadow(b, 200);
        b.shape(Shapes.rrect(const Rect.fromLTRB(50, 60, 210, 230), 20), _steel);
        b.shape(Shapes.polygon(const [Offset(80, 30), Offset(180, 30), Offset(140, 80), Offset(120, 80)]), _steel.shade(0.1));
        b.shape(Shapes.rrect(const Rect.fromLTRB(122, 78, 138, 120), 4), _steel.shade(0.2));
        b.shape(Shapes.rrect(const Rect.fromLTRB(70, 180, 190, 200), 6), _steel.shade(0.15), lineWidth: 1.4);
      }),
      _p('prop/workshop/empty_bottle', (b) {
        b.canvas.drawPath(Shapes.rrect(const Rect.fromLTRB(96, 80, 164, 230), 24), Paint()..color = Palette.sky.tint(0.6).op(0.6));
        b.pencil(Shapes.rrect(const Rect.fromLTRB(96, 80, 164, 230), 24), Palette.sea, width: 2);
        b.pencil(Shapes.rrect(const Rect.fromLTRB(116, 40, 144, 84), 6), Palette.sea, width: 2);
      }),
      _p('prop/workshop/bottle_cap', (b) => b.shape(Shapes.rrect(const Rect.fromLTRB(90, 110, 170, 150), 12), Palette.sea), size: _s),
      _p('prop/workshop/empty_jar', (b) {
        b.canvas.drawPath(Shapes.rrect(const Rect.fromLTRB(70, 90, 190, 230), 28), Paint()..color = Palette.sky.tint(0.6).op(0.6));
        b.pencil(Shapes.rrect(const Rect.fromLTRB(70, 90, 190, 230), 28), Palette.sea, width: 2);
        b.shape(Shapes.rrect(const Rect.fromLTRB(76, 70, 184, 96), 8), Palette.cream.shade(0.1), lineWidth: 1.6);
      }),
      _p('prop/workshop/jar_lid', (b) => b.shape(Shapes.rrect(const Rect.fromLTRB(70, 110, 190, 150), 12), Palette.barn.tint(0.2))),
      _p('prop/workshop/label', (b) {
        b.shape(Shapes.oval(const Offset(130, 130), 160, 100), Palette.cream);
        b.shape(Shapes.heart(const Offset(130, 132), 20), Palette.barn.tint(0.2), lineWidth: 1.4);
      }),
      _p('prop/workshop/oven', (b) => _oven(b, 'closed')),
      _p('prop/workshop/oven_open', (b) => _oven(b, 'open')),
      _p('prop/workshop/oven_glowing', (b) => _oven(b, 'glowing')),
      for (final (v, c) in const [('lump', Color(0xFFF3E3C3)), ('kneaded', Color(0xFFF0DDB6)), ('loaf_raw', Color(0xFFEFD7A8))])
        _p('prop/workshop/dough_$v', (b) {
          final w = v == 'lump' ? 120.0 : 160.0;
          b.shape(Shapes.puffy(const Offset(130, 170), w / 2, 46, bumps: v == 'lump' ? 6 : 10, bumpiness: v == 'lump' ? 0.2 : 0.05), c);
          if (v == 'loaf_raw') {
            for (var i = -1; i <= 1; i++) {
              b.line(Offset(130 + i * 40.0 - 14, 150), Offset(130 + i * 40.0 + 14, 176), c.shade(0.2), width: 3);
            }
          }
        }),
      _p('prop/workshop/baking_tray', (b) => b.shape(Shapes.rrect(const Rect.fromLTRB(30, 180, 230, 206), 8), Palette.charcoal.tint(0.3))),
      _p('prop/workshop/mixing_bowl', (b) {
        _shadow(b, 200);
        b.shape(Shapes.blob(const [Offset(30, 140), Offset(230, 140), Offset(190, 230), Offset(70, 230)], tension: 0.5), Palette.cream.shade(0.05));
        b.shape(Shapes.oval(const Offset(130, 140), 200, 40), Palette.cream.shade(0.2), lineWidth: 1.6);
        b.shape(Shapes.rrect(const Rect.fromLTRB(60, 180, 200, 196), 4), Palette.sea.tint(0.3), outline: false, blotches: 0);
      }),
      _p('prop/workshop/water_jug', (b) {
        b.shape(Shapes.blob(const [Offset(90, 70), Offset(170, 70), Offset(190, 220), Offset(70, 220)], tension: 0.5), Palette.sea.tint(0.35));
        b.stroke(Shapes.curve(const [Offset(176, 100), Offset(216, 130), Offset(184, 180)]), Palette.sea, width: 8);
        b.shape(Shapes.drop(const Offset(130, 160), 16), Palette.cream, lineWidth: 1.2, blotches: 0);
      }),
      _p('prop/workshop/spoon', (b) {
        b.line(const Offset(70, 220), const Offset(170, 70), Palette.wood, width: 12);
        b.shape(Shapes.oval(const Offset(180, 56), 40, 54), Palette.wood);
      }),
      _p('prop/workshop/churn', (b) {
        _shadow(b, 150);
        b.shape(Shapes.polygon(const [Offset(80, 100), Offset(180, 100), Offset(196, 236), Offset(64, 236)]), Palette.wood);
        for (final y in const [130.0, 200.0]) {
          b.line(Offset(72, y), Offset(188, y), Palette.charcoal.tint(0.3), width: 5);
        }
        b.shape(Shapes.oval(const Offset(130, 100), 106, 24), Palette.woodDark, lineWidth: 1.6);
      }),
      _p('prop/workshop/churn_plunger', (b) {
        b.line(const Offset(130, 20), const Offset(130, 200), Palette.woodLight, width: 12);
        b.shape(Shapes.rrect(const Rect.fromLTRB(110, 10, 150, 30), 8), Palette.woodDark);
        b.shape(Shapes.rrect(const Rect.fromLTRB(96, 196, 164, 212), 6), Palette.woodLight);
      }),
      _p('prop/workshop/cheese_mould', (b) {
        _shadow(b, 180);
        b.shape(Shapes.rrect(const Rect.fromLTRB(60, 130, 200, 230), 50), Palette.wood);
        b.shape(Shapes.oval(const Offset(130, 134), 140, 34), Palette.woodDark, lineWidth: 1.6);
        for (var i = 0; i < 5; i++) {
          b.dot(Offset(80 + i * 25.0, 190), 5, Palette.woodDark);
        }
      }),
      _p('prop/workshop/cheese_press', (b) {
        _shadow(b, 200);
        for (final x in const [50.0, 210.0]) {
          b.shape(Shapes.rrect(Rect.fromLTRB(x - 10, 40, x + 10, 236), 4), Palette.woodDark);
        }
        b.shape(Shapes.rrect(const Rect.fromLTRB(40, 40, 220, 64), 6), Palette.woodDark);
        b.line(const Offset(130, 40), const Offset(130, 120), Palette.charcoal, width: 8);
        b.shape(Shapes.rrect(const Rect.fromLTRB(80, 120, 180, 140), 6), Palette.wood);
        b.shape(Shapes.rrect(const Rect.fromLTRB(40, 216, 220, 236), 6), Palette.wood);
      }),
      _p('prop/workshop/wax_paper', (b) => b.shape(Shapes.rrect(const Rect.fromLTRB(40, 120, 220, 200), 8), Palette.lemon.tint(0.4))),
      _p('prop/workshop/honey_extractor', (b) {
        _shadow(b, 200);
        b.shape(Shapes.rrect(const Rect.fromLTRB(50, 60, 210, 236), 60), _steel);
        b.shape(Shapes.oval(const Offset(130, 64), 160, 30), _steel.shade(0.15), lineWidth: 1.6);
        b.line(const Offset(130, 64), const Offset(130, 24), Palette.charcoal, width: 6);
        b.line(const Offset(130, 24), const Offset(190, 24), Palette.charcoal, width: 6);
        b.shape(Shapes.rrect(const Rect.fromLTRB(186, 10, 206, 40), 8), Palette.barn);
        b.shape(Shapes.rrect(const Rect.fromLTRB(110, 200, 150, 220), 4), _steel.shade(0.3));
      }),
      _p('prop/workshop/sieve', (b) {
        b.line(const Offset(40, 130), const Offset(90, 130), Palette.woodDark, width: 10);
        b.shape(Shapes.oval(const Offset(150, 130), 130, 60), _steel.shade(0.05));
        b.hatch(Shapes.oval(const Offset(150, 130), 110, 46), Palette.charcoal, spacing: 8, opacity: 0.35);
      }),
      _p('prop/workshop/spinning_wheel', (b) {
        _shadow(b, 200);
        b.pencil(Shapes.circle(const Offset(140, 110), 80), Palette.woodDark, width: 6);
        for (var i = 0; i < 8; i++) {
          final a = i / 8 * math.pi * 2;
          b.line(const Offset(140, 110), const Offset(140, 110) + Offset(math.cos(a), math.sin(a)) * 78, Palette.wood, width: 3);
        }
        b.line(const Offset(140, 110), const Offset(80, 236), Palette.woodDark, width: 8);
        b.line(const Offset(140, 110), const Offset(200, 236), Palette.woodDark, width: 8);
        b.shape(Shapes.rrect(const Rect.fromLTRB(30, 190, 90, 214), 6), Palette.wood);
      }),
      _p('prop/workshop/wool_roving', (b) => paintWool(b, const Offset(130, 140), 70)),
      for (var i = 1; i <= 3; i++)
        _p('prop/workshop/yarn_stage_$i', (b) => paintYarn(b, const Offset(130, 140), 30.0 + i * 14)),
      _p('prop/workshop/hopper', (b) {
        b.shape(Shapes.polygon(const [Offset(40, 40), Offset(220, 40), Offset(150, 180), Offset(110, 180)]), Palette.wood);
        b.shape(Shapes.rrect(const Rect.fromLTRB(110, 178, 150, 230), 4), Palette.woodDark);
      }),
      _p('prop/workshop/millstone', (b) {
        _shadow(b, 220);
        b.shape(Shapes.oval(const Offset(130, 190), 220, 70), Palette.stone.shade(0.1));
        b.shape(Shapes.oval(const Offset(130, 160), 200, 70), Palette.stone);
        b.dot(const Offset(130, 160), 12, Palette.charcoal);
      }),
      _p('prop/workshop/flour_sack_empty', (b) {
        final sack = Shapes.blob(const [Offset(80, 120), Offset(180, 120), Offset(200, 230), Offset(60, 230)], tension: 0.5);
        b.shape(sack, const Color(0xFFEDE0C8).shade(0.04));
        b.shape(Shapes.oval(const Offset(130, 120), 110, 24), const Color(0xFFEDE0C8).shade(0.2), lineWidth: 1.4);
      }),
      _p('prop/workshop/paper_bag', (b) {
        b.shape(Shapes.polygon(const [Offset(70, 90), Offset(190, 90), Offset(200, 236), Offset(60, 236)]), Palette.woodLight);
        b.stroke(Shapes.curve(const [Offset(70, 110), Offset(130, 118), Offset(190, 110)]), Palette.woodDark, width: 2);
      }),
      _p('prop/workshop/recipe_card', (b) {
        b.shape(Shapes.rrect(const Rect.fromLTRB(20, 30, 240, 230), 18), Palette.cream);
        b.line(const Offset(130, 60), const Offset(130, 200), Palette.stone, width: 2);
      }),
      _p('prop/workshop/cloth_cover', (b) {
        b.shape(Shapes.blob(const [Offset(30, 236), Offset(40, 60), Offset(130, 30), Offset(220, 60), Offset(230, 236)], tension: 0.5), Palette.lavender.tint(0.3));
        for (var i = 0; i < 4; i++) {
          b.stroke(Shapes.curve([Offset(60 + i * 46.0, 60), Offset(70 + i * 46.0, 230)]), Palette.lavender.shade(0.15), width: 2, alpha: 0.6);
        }
      }),
    ];

void _pot(Brush b, {required bool bubbling}) {
  _shadow(b, 220);
  // Little stove.
  b.shape(Shapes.rrect(const Rect.fromLTRB(40, 190, 220, 236), 10), Palette.charcoal.tint(0.3));
  if (bubbling) {
    for (var i = 0; i < 3; i++) {
      b.shape(Shapes.drop(Offset(100 + i * 30.0, 204), 10), Palette.carrot, lineWidth: 1, blotches: 0);
    }
  }
  b.shape(Shapes.blob(const [Offset(40, 100), Offset(220, 100), Offset(206, 190), Offset(54, 190)], tension: 0.4), Palette.barn.tint(0.05));
  b.shape(Shapes.oval(const Offset(130, 100), 190, 40), bubbling ? const Color(0xFFD9505F) : Palette.charcoal.tint(0.3), lineWidth: 1.8);
  for (final x in const [30.0, 230.0]) {
    b.shape(Shapes.rrect(Rect.fromLTRB(x - 14, 110, x + 14, 126), 6), Palette.barn.shade(0.2));
  }
  if (bubbling) {
    for (final o in const [Offset(100, 96), Offset(150, 102), Offset(126, 92)]) {
      b.shape(Shapes.circle(o, 8), const Color(0xFFE77A86), lineWidth: 1.2, blotches: 0);
    }
    for (var i = 0; i < 3; i++) {
      b.shape(Shapes.puffy(Offset(90 + i * 40.0, 50 - i * 8.0), 18, 14, bumps: 5), Palette.cream.op(0.9), lineWidth: 1.2, blotches: 0);
    }
  }
}

void _juicer(Brush b, {required bool pressed}) {
  _shadow(b, 200);
  b.shape(Shapes.rrect(const Rect.fromLTRB(60, 100, 200, 236), 16), Palette.leaf.tint(0.2));
  b.shape(Shapes.polygon(const [Offset(60, 60), Offset(200, 60), Offset(170, 110), Offset(90, 110)]), Palette.leaf.tint(0.35));
  b.shape(Shapes.rrect(const Rect.fromLTRB(118, 180, 142, 200), 4), _steel.shade(0.2));
  // Lever.
  final end = pressed ? const Offset(244, 150) : const Offset(244, 40);
  b.line(const Offset(200, 120), end, Palette.charcoal.tint(0.2), width: 10);
  b.shape(Shapes.circle(end, 16), Palette.barn);
  if (pressed) {
    b.shape(Shapes.drop(const Offset(130, 216), 9), Palette.sunflower, lineWidth: 1, blotches: 0);
  }
}

void _oven(Brush b, String state) {
  _shadow(b, 240);
  b.shape(Shapes.blob(const [Offset(20, 236), Offset(20, 100), Offset(130, 20), Offset(240, 100), Offset(240, 236)], tension: 0.5), Palette.barn.tint(0.25));
  final mouth = Shapes.blob(const [Offset(70, 220), Offset(70, 150), Offset(130, 110), Offset(190, 150), Offset(190, 220)], tension: 0.5);
  b.shape(mouth, state == 'glowing' ? Palette.carrot.tint(0.2) : Palette.charcoal.tint(0.3));
  if (state == 'glowing') {
    b.canvas.drawCircle(const Offset(130, 180), 120, Paint()..shader = Gradient.radial(const Offset(130, 180), 120, [Palette.sunflower.op(0.5), Palette.sunflower.op(0)]));
    paintBread(b, const Offset(130, 196), 30);
  }
  if (state == 'closed') {
    b.shape(Shapes.rrect(const Rect.fromLTRB(66, 140, 194, 224), 20), Palette.woodDark);
    b.shape(Shapes.rrect(const Rect.fromLTRB(110, 168, 150, 180), 6), Palette.sunflower);
  }
}

List<ArtAsset> _marketProps() => [
      _p('prop/market/speech_bubble', (b) {
        final bubble = Shapes.rrect(const Rect.fromLTRB(10, 10, 250, 190), 40);
        b.shape(bubble, Palette.cream, line: Palette.woodDark, lineWidth: 3, bloom: false);
        b.shape(Shapes.triangle(const Offset(60, 184), const Offset(110, 186), const Offset(56, 240)), Palette.cream, line: Palette.woodDark, lineWidth: 3, bloom: false);
        b.canvas.drawRect(const Rect.fromLTRB(60, 178, 106, 190), Paint()..color = Palette.cream);
      }),
      _p('prop/market/dot_empty', (b) => b.pencil(Shapes.circle(const Offset(40, 40), 26), Palette.woodDark, width: 4), size: const Size(80, 80)),
      _p('prop/market/dot_full', (b) => b.shape(Shapes.circle(const Offset(40, 40), 26), Palette.leaf, lineWidth: 3), size: const Size(80, 80)),
      _p('prop/market/pull_cart', (b) {
        _shadow(b, 220);
        b.line(const Offset(200, 160), const Offset(256, 100), Palette.woodDark, width: 8);
        b.shape(Shapes.rrect(const Rect.fromLTRB(20, 110, 210, 190), 12), Palette.wood);
        for (var i = 1; i < 4; i++) {
          b.line(Offset(20 + i * 48.0, 116), Offset(20 + i * 48.0, 184), Palette.woodDark, width: 2);
        }
        b.shape(Shapes.ring(const Offset(70, 200), 34, 24), Palette.woodDark);
        b.shape(Shapes.ring(const Offset(170, 200), 34, 24), Palette.woodDark);
      }),
      _p('prop/market/coin', (b) => paintCoin(b, const Offset(60, 60), 48), size: const Size(120, 120)),
      _p('prop/market/coin_stack', (b) {
        for (var i = 0; i < 4; i++) {
          b.shape(Shapes.oval(Offset(60, 96 - i * 16.0), 90, 30), Palette.sunflower.shade(0.05 * (i % 2)), line: Palette.sunflower.shade(0.45), lineWidth: 2);
        }
        paintCoin(b, const Offset(60, 40), 34);
      }, size: const Size(120, 130)),
      _p('prop/market/checkmark_leaf', (b) {
        b.shape(Shapes.circle(const Offset(60, 60), 50), Palette.leaf);
        b.stroke(Shapes.curve(const [Offset(36, 62), Offset(54, 80), Offset(86, 40)], tension: 0.2), Palette.cream, width: 10);
      }, size: const Size(120, 120)),
      _p('prop/market/sort_sign_fruit', (b) => _sign(b, (b) => paintApple(b, const Offset(130, 120), 40)), size: const Size(260, 220)),
      _p('prop/market/sort_sign_veg', (b) => _sign(b, (b) => paintCarrot(b, const Offset(130, 120), 40)), size: const Size(260, 220)),
      _p('prop/market/sort_sign_big', (b) => _sign(b, (b) => paintPumpkin(b, const Offset(130, 124), 46)), size: const Size(260, 220)),
      _p('prop/market/sort_sign_small', (b) => _sign(b, (b) => paintStrawberry(b, const Offset(130, 124), 26)), size: const Size(260, 220)),
      _p('prop/market/bell', (b) {
        b.shape(Shapes.blob(const [Offset(60, 110), Offset(70, 50), Offset(100, 30), Offset(130, 50), Offset(140, 110)], tension: 0.6), Palette.sunflower);
        b.shape(Shapes.rrect(const Rect.fromLTRB(52, 106, 148, 120), 6), Palette.sunflower.shade(0.15));
        b.dot(const Offset(100, 128), 10, Palette.sunflower.shade(0.3));
      }, size: const Size(200, 150)),
    ];

void paintCoin(Brush b, Offset c, double r) {
  b.shape(Shapes.circle(c, r), Palette.sunflower, line: Palette.sunflower.shade(0.45), lineWidth: 2.4);
  b.pencil(Shapes.circle(c, r * 0.72), Palette.sunflower.shade(0.35), width: 2);
  b.shape(Shapes.star(c, r * 0.4, r * 0.18), Palette.sunflower.tint(0.4), lineWidth: 1.4, blotches: 0, bloom: false);
}

void _sign(Brush b, void Function(Brush) picture) {
  b.shape(Shapes.rrect(const Rect.fromLTRB(20, 30, 240, 210), 20), Palette.woodLight);
  b.shape(Shapes.rrect(const Rect.fromLTRB(40, 50, 220, 190), 14), Palette.cream, lineWidth: 1.6, blotches: 0);
  picture(b);
}
