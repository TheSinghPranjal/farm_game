import 'dart:math' as math;
import 'dart:ui';

import '../../constants/palette.dart';
import '../art_asset.dart';
import '../brush.dart';
import '../shapes.dart';
import 'produce.dart';
import 'vehicles.dart' show paintWheel;

/// The 24 placeable farm decorations (LEVEL_PROGRESSION_SPECIFICATION.md §6).
const decorationIds = [
  'wooden_fence', 'white_picket_fence', 'stone_path', 'flower_path', 'apple_sapling',
  'pine_tree', 'cherry_tree', 'tulip_pot', 'sunflower_patch', 'bench', 'swing',
  'scarecrow', 'birdhouse', 'wishing_well', 'haystack_pile', 'wheelbarrow', 'mailbox',
  'lantern_post', 'bunny_statue', 'duck_statue', 'lily_pad_set', 'stepping_stones',
  'little_bridge', 'golden_tractor',
];

const _size = Size(220, 220);
const _g = Offset(110, 200); // ground point

List<ArtAsset> decorationArt() => [
      for (final id in decorationIds) ArtAsset('decoration/$id', _size, (b, s) => _paint(b, id)),
    ];

void _shadow(Brush b, double w) => b.shadow(Rect.fromCenter(center: _g, width: w, height: 22));

void _post(Brush b, double x, double top, Color c, {double w = 14}) =>
    b.shape(Shapes.rrect(Rect.fromLTRB(x - w / 2, top, x + w / 2, _g.dy), 4), c, lineWidth: 1.6);

void _paint(Brush b, String id) {
  switch (id) {
    case 'wooden_fence':
      _shadow(b, 200);
      for (final x in const [30.0, 110.0, 190.0]) {
        _post(b, x, 100, Palette.woodLight);
      }
      for (final y in const [126.0, 166.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(14, y, 206, y + 14), 4), Palette.woodLight.shade(0.06), lineWidth: 1.6);
      }
    case 'white_picket_fence':
      _shadow(b, 200);
      for (var x = 24.0; x <= 200; x += 34) {
        b.shape(Shapes.polygon([Offset(x - 11, 200), Offset(x - 11, 110), Offset(x, 94), Offset(x + 11, 110), Offset(x + 11, 200)]), Palette.cream, lineWidth: 1.6, blotches: 0);
      }
      b.shape(Shapes.rrect(const Rect.fromLTRB(8, 136, 212, 148), 3), Palette.cream.shade(0.05), lineWidth: 1.4, blotches: 0);
    case 'stone_path':
      for (var i = 0; i < 5; i++) {
        b.shape(Shapes.oval(Offset(50 + i * 30.0, 196 - i * 26.0), 70 - i * 6.0, 32 - i * 2.0), Palette.stone, lineWidth: 1.6);
      }
    case 'flower_path':
      for (var i = 0; i < 4; i++) {
        b.shape(Shapes.oval(Offset(70 + i * 26.0, 196 - i * 30.0), 60, 26), Palette.stone.tint(0.2), lineWidth: 1.4);
      }
      for (var i = 0; i < 6; i++) {
        paintFlowerHead(b, Offset(24 + i * 34.0, 190 - (i.isEven ? 0 : 90.0) - i * 8), 12, const ['tulip', 'daisy', 'poppy'][i % 3]);
      }
    case 'apple_sapling':
      _shadow(b, 100);
      b.shape(Shapes.rrect(const Rect.fromLTRB(104, 110, 116, 200), 4), Palette.wood, lineWidth: 1.4);
      b.shape(Shapes.puffy(const Offset(110, 96), 50, 44, bumps: 7), Palette.leaf);
      paintApple(b, const Offset(92, 104), 9);
      paintApple(b, const Offset(128, 88), 9);
      b.shape(Shapes.oval(_g, 80, 20), Palette.soil, lineWidth: 1.2, blotches: 0);
    case 'pine_tree':
      _shadow(b, 120);
      b.shape(Shapes.rrect(const Rect.fromLTRB(100, 160, 120, 200), 4), Palette.wood);
      for (var i = 0; i < 3; i++) {
        final y = 170.0 - i * 44;
        b.shape(Shapes.triangle(Offset(110 - 70 + i * 16.0, y), Offset(110, y - 80), Offset(110 + 70 - i * 16.0, y)), Palette.foliageDark.tint(i * 0.08));
      }
    case 'cherry_tree':
      _shadow(b, 140);
      b.shape(Shapes.rrect(const Rect.fromLTRB(100, 110, 120, 200), 5), Palette.woodDark);
      b.shape(Shapes.puffy(const Offset(110, 84), 80, 62, bumps: 8), Palette.pink.tint(0.25));
      for (var i = 0; i < 9; i++) {
        final a = i * 0.7;
        b.dot(Offset(110 + math.cos(a) * 50, 84 + math.sin(a) * 36), 5, Palette.pink.shade(0.2));
      }
    case 'tulip_pot':
      _shadow(b, 110);
      for (var i = -1; i <= 1; i++) {
        b.line(Offset(110 + i * 10.0, 140), Offset(110 + i * 26.0, 70), Palette.leaf, width: 4);
        paintFlowerHead(b, Offset(110 + i * 26.0, 66), 20, 'tulip');
      }
      b.shape(Shapes.polygon(const [Offset(66, 130), Offset(154, 130), Offset(140, 200), Offset(80, 200)]), Palette.barn.tint(0.1));
      b.shape(Shapes.rrect(const Rect.fromLTRB(60, 124, 160, 140), 5), Palette.barn.tint(0.15), lineWidth: 1.4);
    case 'sunflower_patch':
      _shadow(b, 180);
      for (var i = 0; i < 3; i++) {
        final x = 50.0 + i * 60;
        final top = 70.0 + (i.isOdd ? -20 : 10);
        b.line(Offset(x, 200), Offset(x, top), Palette.leaf.shade(0.1), width: 6);
        b.shape(Shapes.leaf(Offset(x, 150), Offset(x + 30, 130), 16), Palette.leaf, lineWidth: 1.2, blotches: 0);
        paintSunflowerHead(b, Offset(x, top), 30);
      }
    case 'bench':
      _shadow(b, 190);
      for (final x in const [40.0, 180.0]) {
        _post(b, x, 140, Palette.woodDark, w: 12);
      }
      b.shape(Shapes.rrect(const Rect.fromLTRB(20, 130, 200, 150), 6), Palette.wood);
      for (final y in const [80.0, 104.0]) {
        b.shape(Shapes.rrect(Rect.fromLTRB(24, y, 196, y + 16), 6), Palette.wood);
      }
      for (final x in const [40.0, 180.0]) {
        b.line(Offset(x, 80), Offset(x, 132), Palette.woodDark, width: 8);
      }
    case 'swing':
      _shadow(b, 190);
      b.stroke(Shapes.curve(const [Offset(30, 200), Offset(60, 30)]), Palette.woodDark, width: 12);
      b.stroke(Shapes.curve(const [Offset(190, 200), Offset(160, 30)]), Palette.woodDark, width: 12);
      b.shape(Shapes.rrect(const Rect.fromLTRB(40, 20, 180, 38), 6), Palette.wood);
      b.line(const Offset(84, 36), const Offset(84, 150), Palette.charcoal, width: 2.5);
      b.line(const Offset(136, 36), const Offset(136, 150), Palette.charcoal, width: 2.5);
      b.shape(Shapes.rrect(const Rect.fromLTRB(70, 146, 150, 162), 6), Palette.barn);
    case 'scarecrow':
      _shadow(b, 90);
      _post(b, 110, 40, Palette.wood, w: 12);
      b.line(const Offset(30, 100), const Offset(190, 100), Palette.wood, width: 10);
      b.shape(Shapes.blob(const [Offset(70, 92), Offset(150, 92), Offset(160, 170), Offset(60, 170)], tension: 0.3), Palette.sea.desaturate(0.3));
      for (final o in const [Offset(90, 120), Offset(130, 140)]) {
        b.shape(Shapes.rrect(Rect.fromCenter(center: o, width: 20, height: 18), 3), Palette.barn.tint(0.2), lineWidth: 1.2, blotches: 0);
      }
      for (final x in const [28.0, 192.0]) {
        b.shape(Shapes.puffy(Offset(x, 100), 12, 10, bumps: 5, bumpiness: 0.4), Palette.sunflower.shade(0.1), lineWidth: 1.2, blotches: 0);
      }
      b.shape(Shapes.circle(const Offset(110, 66), 30), const Color(0xFFE8D3A6));
      b.eye(const Offset(100, 62), 4);
      b.eye(const Offset(120, 62), 4);
      b.smile(const Offset(110, 76), 16);
      b.shape(Shapes.oval(const Offset(110, 40), 96, 18), Palette.sunflower.tint(0.1));
      b.shape(Shapes.blob(const [Offset(84, 42), Offset(92, 14), Offset(128, 14), Offset(136, 42)], tension: 0.5), Palette.sunflower.tint(0.05));
    case 'birdhouse':
      _shadow(b, 70);
      _post(b, 110, 110, Palette.woodDark, w: 12);
      b.shape(Shapes.rrect(const Rect.fromLTRB(70, 60, 150, 130), 6), Palette.sea.tint(0.2));
      b.shape(Shapes.triangle(const Offset(58, 66), const Offset(110, 20), const Offset(162, 66)), Palette.barn);
      b.shape(Shapes.circle(const Offset(110, 92), 14), Palette.charcoal);
      b.line(const Offset(110, 112), const Offset(110, 124), Palette.woodDark, width: 4);
    case 'wishing_well':
      _shadow(b, 170);
      b.shape(Shapes.rrect(const Rect.fromLTRB(40, 120, 180, 200), 16), Palette.stone);
      for (var y = 136.0; y < 200; y += 22) {
        for (var x = 50.0 + (y % 44 == 4 ? 14 : 0); x < 176; x += 30) {
          b.stroke(Shapes.curve([Offset(x, y), Offset(x + 24, y)]), Palette.stone.shade(0.3), width: 1.4, alpha: 0.6);
        }
      }
      for (final x in const [54.0, 166.0]) {
        _post(b, x, 50, Palette.wood, w: 10);
      }
      b.shape(Shapes.triangle(const Offset(30, 60), const Offset(110, 10), const Offset(190, 60)), Palette.barn);
      b.line(const Offset(110, 60), const Offset(110, 110), Palette.charcoal, width: 2);
      b.shape(Shapes.rrect(const Rect.fromLTRB(96, 106, 124, 128), 4), Palette.woodLight, lineWidth: 1.2);
    case 'haystack_pile':
      _shadow(b, 190);
      b.shape(Shapes.puffy(const Offset(110, 150), 90, 54, bumps: 9, bumpiness: 0.15), Palette.sunflower.shade(0.12));
      b.shape(Shapes.puffy(const Offset(110, 104), 56, 40, bumps: 7, bumpiness: 0.18), Palette.sunflower.shade(0.06));
      final rnd = [const Offset(70, 140), const Offset(130, 160), const Offset(100, 100), const Offset(150, 130)];
      for (final p in rnd) {
        b.line(p, p + const Offset(20, -6), Palette.sunflower.shade(0.4), width: 2);
      }
    case 'wheelbarrow':
      _shadow(b, 170);
      b.line(const Offset(120, 150), const Offset(200, 110), Palette.woodDark, width: 8);
      b.shape(Shapes.polygon(const [Offset(30, 100), Offset(160, 100), Offset(140, 160), Offset(56, 160)]), Palette.sea.desaturate(0.3));
      paintPumpkin(b, const Offset(80, 90), 20);
      paintCarrot(b, const Offset(120, 86), 18);
      paintWheel(b, const Offset(70, 176), 24);
    case 'mailbox':
      _shadow(b, 70);
      _post(b, 110, 110, Palette.wood, w: 14);
      b.shape(Shapes.blob(const [Offset(60, 120), Offset(60, 80), Offset(110, 56), Offset(160, 80), Offset(160, 120)], tension: 0.5), Palette.barn);
      b.shape(Shapes.rrect(const Rect.fromLTRB(150, 60, 158, 100), 2), Palette.sunflower, lineWidth: 1.2);
      b.shape(Shapes.heart(const Offset(110, 96), 10), Palette.cream, lineWidth: 1.2, blotches: 0);
    case 'lantern_post':
      _shadow(b, 60);
      _post(b, 110, 50, Palette.charcoal.tint(0.25), w: 10);
      b.line(const Offset(110, 50), const Offset(150, 50), Palette.charcoal.tint(0.25), width: 6);
      b.canvas.drawCircle(const Offset(150, 84), 46, Paint()..shader = Gradient.radial(const Offset(150, 84), 46, [Palette.sunflower.tint(0.4).op(0.6), Palette.sunflower.op(0)]));
      b.shape(Shapes.rrect(const Rect.fromLTRB(134, 60, 166, 104), 6), Palette.lemon.tint(0.3), line: Palette.charcoal, lineWidth: 2);
    case 'bunny_statue':
      _shadow(b, 110);
      b.shape(Shapes.rrect(const Rect.fromLTRB(60, 170, 160, 200), 6), Palette.stone.shade(0.1));
      b.shape(Shapes.oval(const Offset(110, 140), 80, 70), Palette.stone.tint(0.2));
      b.shape(Shapes.circle(const Offset(110, 92), 30), Palette.stone.tint(0.2));
      b.shape(Shapes.leaf(const Offset(98, 70), const Offset(88, 20), 18), Palette.stone.tint(0.2));
      b.shape(Shapes.leaf(const Offset(122, 70), const Offset(136, 22), 18), Palette.stone.tint(0.2));
      b.closedEye(const Offset(100, 92), 5);
      b.closedEye(const Offset(120, 92), 5);
    case 'duck_statue':
      _shadow(b, 110);
      b.shape(Shapes.rrect(const Rect.fromLTRB(60, 170, 160, 200), 6), Palette.stone.shade(0.1));
      b.shape(Shapes.blob(const [Offset(50, 140), Offset(90, 120), Offset(150, 124), Offset(160, 166), Offset(70, 170)]), Palette.lemon);
      b.shape(Shapes.circle(const Offset(140, 96), 28), Palette.lemon);
      b.shape(Shapes.blob(const [Offset(160, 100), Offset(188, 106), Offset(160, 114)], tension: 0.4), Palette.carrot, lineWidth: 1.4);
      b.eye(const Offset(146, 90), 4);
    case 'lily_pad_set':
      b.shape(Shapes.oval(const Offset(110, 160), 210, 80), Palette.water, lineWidth: 1.6);
      for (final o in const [Offset(70, 156), Offset(150, 166)]) {
        b.shape(Shapes.blob([o + const Offset(-30, 0), o + const Offset(0, -18), o + const Offset(30, 0), o + const Offset(0, 16), o + const Offset(4, 0)], tension: 0.6), Palette.leaf);
      }
      paintFlowerHead(b, const Offset(76, 148), 14, 'tulip');
    case 'stepping_stones':
      for (var i = 0; i < 4; i++) {
        b.shape(Shapes.blob([
          Offset(40 + i * 44.0, 190 - i * 34.0), Offset(64 + i * 44.0, 176 - i * 34.0),
          Offset(90 + i * 44.0, 186 - i * 34.0), Offset(70 + i * 44.0, 204 - i * 34.0),
        ]), Palette.stone, lineWidth: 1.6);
      }
    case 'little_bridge':
      _shadow(b, 200);
      final deck = Shapes.blob(const [Offset(10, 180), Offset(60, 120), Offset(160, 120), Offset(210, 180), Offset(160, 150), Offset(60, 150)], tension: 0.6);
      b.shape(deck, Palette.wood);
      b.stroke(Shapes.curve(const [Offset(14, 150), Offset(110, 80), Offset(206, 150)]), Palette.woodDark, width: 6);
      for (var i = 0; i < 5; i++) {
        final x = 40.0 + i * 35;
        b.line(Offset(x, 150 - math.sin((x - 14) / 192 * math.pi) * 66), Offset(x, 150 - math.sin((x - 14) / 192 * math.pi) * 30), Palette.woodDark, width: 4);
      }
    case 'golden_tractor':
      _shadow(b, 190);
      b.shape(Shapes.rrect(const Rect.fromLTRB(40, 170, 180, 200), 8), Palette.stone.shade(0.05));
      b.shape(Shapes.blob(const [Offset(50, 150), Offset(80, 100), Offset(120, 96), Offset(130, 120), Offset(190, 120), Offset(196, 160), Offset(50, 160)], tension: 0.3), Palette.sunflower);
      b.shape(Shapes.rrect(const Rect.fromLTRB(70, 60, 120, 100), 8), Palette.sunflower.shade(0.1), lineWidth: 1.6);
      paintWheel(b, const Offset(80, 160), 28, hub: Palette.sunflower);
      paintWheel(b, const Offset(170, 168), 18, hub: Palette.sunflower);
      for (final o in const [Offset(40, 70), Offset(190, 90), Offset(150, 50)]) {
        b.shape(Shapes.star(o, 12, 5, points: 4), Palette.lemon.tint(0.3), lineWidth: 1, blotches: 0, bloom: false);
      }
  }
}
