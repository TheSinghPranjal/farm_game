import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

/// Core palette tokens (docs/ASSET_BIBLE.md §3). Every painted asset draws
/// from these tokens or tints/shades of them so the whole game stays in one
/// consistent storybook style.
abstract final class Palette {
  static const paper = Color(0xFFFFF4E4);
  static const grass = Color(0xFFA7C88E);
  static const leaf = Color(0xFF75A86F);
  static const foliageDark = Color(0xFF547C51);
  static const soil = Color(0xFFA77C59);
  static const soilWet = Color(0xFF7E5B40);
  static const barn = Color(0xFFC97868);
  static const sky = Color(0xFFB8DFEE);
  static const water = Color(0xFF91C8DC);
  static const sunflower = Color(0xFFF5D36D);
  static const carrot = Color(0xFFEE994C);
  static const apple = Color(0xFFDC7770);
  static const ink = Color(0xFF3E4A3A);
  static const cream = Color(0xFFFFF9F0);
  static const lavender = Color(0xFFB9A7D6);
  static const woodLight = Color(0xFFD9B48A);

  // Supporting tones derived from the core palette (kept named for reuse).
  static const wood = Color(0xFFB98A62);
  static const woodDark = Color(0xFF8E6748);
  static const stone = Color(0xFFC9C2B6);
  static const pink = Color(0xFFF2B5B0);
  static const blush = Color(0xFFF3A98C);
  static const lemon = Color(0xFFF7E27E);
  static const plum = Color(0xFF9C7BB8);
  static const sea = Color(0xFF7FB3C9);
  static const brown = Color(0xFF8A6A50);
  static const greyWool = Color(0xFFD8D4CC);
  static const charcoal = Color(0xFF5A5550);
}

extension ColorTone on Color {
  /// Darker version (amount 0..1 of lightness removed, relative).
  Color shade(double amount) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withLightness((hsl.lightness * (1 - amount)).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: a);
  }

  /// Lighter version (moves lightness toward 1 by amount).
  Color tint(double amount) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withLightness(
            (hsl.lightness + (1 - hsl.lightness) * amount).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: a);
  }

  Color desaturate(double amount) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withSaturation((hsl.saturation * (1 - amount)).clamp(0.0, 1.0))
        .toColor()
        .withValues(alpha: a);
  }

  Color op(double opacity) => withValues(alpha: opacity);

  /// Pencil line colour for a fill: darker, slightly desaturated, never black.
  Color get pencil => Color.lerp(shade(0.45).desaturate(0.25), Palette.ink, 0.25)!;
}
