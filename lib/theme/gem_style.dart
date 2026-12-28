import 'package:flutter/material.dart';

import '../models/gem.dart';

/// Visual identity of every gem type.
class GemStyle {
  final Color base;
  final Color light;
  final Color dark;

  const GemStyle(this.base, this.light, this.dark);
}

class GemStyles {
  static const Map<GemType, GemStyle> all = {
    GemType.ruby: GemStyle(Color(0xFFE01E5A), Color(0xFFFF9DB8), Color(0xFF7A0A2E)),
    GemType.sapphire: GemStyle(Color(0xFF2563EB), Color(0xFF9DC4FF), Color(0xFF0B2B7A)),
    GemType.emerald: GemStyle(Color(0xFF10B981), Color(0xFF9AF5D0), Color(0xFF065F46)),
    GemType.topaz: GemStyle(Color(0xFFF5B301), Color(0xFFFFE89A), Color(0xFF8A6200)),
    GemType.amethyst: GemStyle(Color(0xFFA855F7), Color(0xFFE3C2FF), Color(0xFF4C1D95)),
    GemType.aquamarine: GemStyle(Color(0xFF22D3EE), Color(0xFFB5F4FF), Color(0xFF0E7490)),
    GemType.citrine: GemStyle(Color(0xFFFF7A1A), Color(0xFFFFC896), Color(0xFF8A3A00)),
  };

  static GemStyle of(GemType t) => all[t]!;

  static const List<GemType> order = [
    GemType.ruby,
    GemType.sapphire,
    GemType.emerald,
    GemType.topaz,
    GemType.amethyst,
    GemType.aquamarine,
    GemType.citrine,
  ];
}

class AppColors {
  static const bgTop = Color(0xFF140B33);
  static const bgBottom = Color(0xFF060318);
  static const panel = Color(0xFF1D1440);
  static const panelLight = Color(0xFF2B1F5C);
  static const gold = Color(0xFFFFD166);
  static const goldDeep = Color(0xFFC9932A);
  static const textSoft = Color(0xFFB9AEE0);
  static const boardFrame = Color(0xFF241956);
}
