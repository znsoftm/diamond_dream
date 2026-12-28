import 'package:flutter/material.dart';

/// One selectable night-sky backdrop skin.
///
/// Every skin keeps the same deep-night family (dark background, light gems)
/// but shifts the distant sky hue so the playfield can feel different while
/// gems stay equally readable.
@immutable
class BackdropStyle {
  const BackdropStyle({
    required this.id,
    required this.name,
    required this.tagline,
    required this.top,
    required this.mid,
    required this.bottom,
    required this.glow,
    required this.boardA,
    required this.boardB,
    required this.boardC,
    required this.holeA,
    required this.holeB,
  });

  final String id;
  final String name;
  final String tagline;

  /// Vertical sky gradient, top -> bottom.
  final Color top;
  final Color mid;
  final Color bottom;

  /// Accent light of this skin (halo, board glow, sparkle tint).
  final Color glow;

  /// Board frame gradient.
  final Color boardA;
  final Color boardB;
  final Color boardC;

  /// Empty cell socket gradient.
  final Color holeA;
  final Color holeB;

  List<Color> get gradient => [top, mid, bottom];

  Color get glowSoft => Color.lerp(glow, Colors.white, 0.55)!;
}

class BackdropStyles {
  static const String fallbackId = 'violet';

  /// Selectable night-sky skins; the gem palette stays the same on every one.
  static const List<BackdropStyle> all = [
    BackdropStyle(
      id: 'violet',
      name: '星夜紫',
      tagline: '皇家夜空',
      top: Color(0xFF1C1145),
      mid: Color(0xFF0B0526),
      bottom: Color(0xFF04020F),
      glow: Color(0xFF8B5CF6),
      boardA: Color(0xFF3B2A7E),
      boardB: Color(0xFF22164E),
      boardC: Color(0xFF130C32),
      holeA: Color(0xFF150E36),
      holeB: Color(0xFF241A52),
    ),
    BackdropStyle(
      id: 'midnight',
      name: '午夜蓝',
      tagline: '深海星穹',
      top: Color(0xFF0E2350),
      mid: Color(0xFF07122E),
      bottom: Color(0xFF03060F),
      glow: Color(0xFF38BDF8),
      boardA: Color(0xFF1E3E7A),
      boardB: Color(0xFF12274E),
      boardC: Color(0xFF0A1632),
      holeA: Color(0xFF0C1B3A),
      holeB: Color(0xFF16305A),
    ),
    BackdropStyle(
      id: 'rose',
      name: '玫瑰夜',
      tagline: '红丝绒暮色',
      top: Color(0xFF3A0F2E),
      mid: Color(0xFF1A0618),
      bottom: Color(0xFF07020A),
      glow: Color(0xFFF43F8E),
      boardA: Color(0xFF6E1E50),
      boardB: Color(0xFF3E1034),
      boardC: Color(0xFF230A20),
      holeA: Color(0xFF2C0C26),
      holeB: Color(0xFF47163C),
    ),
    BackdropStyle(
      id: 'emerald',
      name: '翡翠夜',
      tagline: '雨林深潭',
      top: Color(0xFF0B3327),
      mid: Color(0xFF051A16),
      bottom: Color(0xFF010806),
      glow: Color(0xFF34D399),
      boardA: Color(0xFF17553F),
      boardB: Color(0xFF0D3328),
      boardC: Color(0xFF071C17),
      holeA: Color(0xFF0A241D),
      holeB: Color(0xFF133A2F),
    ),
    BackdropStyle(
      id: 'amber',
      name: '琥珀夜',
      tagline: '暖金烛影',
      top: Color(0xFF3B2510),
      mid: Color(0xFF1B0F06),
      bottom: Color(0xFF080402),
      glow: Color(0xFFF59E0B),
      boardA: Color(0xFF6B4418),
      boardB: Color(0xFF3D2410),
      boardC: Color(0xFF211208),
      holeA: Color(0xFF2B190C),
      holeB: Color(0xFF45291A),
    ),
    BackdropStyle(
      id: 'graphite',
      name: '曜石黑',
      tagline: '冷光石庭',
      top: Color(0xFF20242E),
      mid: Color(0xFF10121A),
      bottom: Color(0xFF05060A),
      glow: Color(0xFF94A3B8),
      boardA: Color(0xFF3B4152),
      boardB: Color(0xFF222634),
      boardC: Color(0xFF12141C),
      holeA: Color(0xFF15171F),
      holeB: Color(0xFF272B38),
    ),
  ];

  static BackdropStyle byId(String? id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return all.first;
  }
}
