import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/gem.dart';
import '../../services/progress_store.dart';
import '../../theme/backdrop_style.dart';
import '../../theme/gem_style.dart';
import '../widgets/common.dart';

/// Backdrop skin picker: live preview cards, one tap to switch the night sky.
class BackdropScreen extends StatelessWidget {
  const BackdropScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Backdrop(),
          const Motes(count: 18),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.gold),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Text(
                        '背景皮肤',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.gold,
                          letterSpacing: 2,
                        ),
                      ),
                      const Spacer(),
                      AnimatedBuilder(
                        animation: store,
                        builder: (context, _) => Text(
                          BackdropStyles.byId(store.backdropId).name,
                          style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    '夜空越深，宝石越亮。选一款衬托你手气的夜色。',
                    style: TextStyle(color: AppColors.textSoft, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: AnimatedBuilder(
                    animation: store,
                    builder: (context, _) {
                      final active = store.backdropId;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 280,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 1.15,
                        ),
                        itemCount: BackdropStyles.all.length,
                        itemBuilder: (context, i) {
                          final skin = BackdropStyles.all[i];
                          return _SkinCard(
                            skin: skin,
                            selected: skin.id == active,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              store.setBackdropId(skin.id);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkinCard extends StatelessWidget {
  const _SkinCard({required this.skin, required this.selected, required this.onTap});

  final BackdropStyle skin;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: skin.gradient,
            stops: const [0.0, 0.55, 1.0],
          ),
          border: Border.all(
            color: selected ? AppColors.gold : Colors.white.withValues(alpha: 0.16),
            width: selected ? 2.4 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: skin.glow.withValues(alpha: selected ? 0.42 : 0.16),
              blurRadius: selected ? 22 : 12,
              spreadRadius: selected ? 1 : 0,
            ),
          ],
        ),
        child: Stack(
          children: [
            // Soft top glow like the real backdrop.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  gradient: RadialGradient(
                    center: const Alignment(0.0, -1.1),
                    radius: 1.2,
                    colors: [
                      skin.glow.withValues(alpha: 0.38),
                      skin.glow.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          skin.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle_rounded, color: AppColors.gold, size: 22),
                    ],
                  ),
                  Text(
                    skin.tagline,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  // Mini gem row preview so the skin is judged with gems on it.
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: skin.glow.withValues(alpha: 0.4)),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _MiniGem(type: GemType.ruby),
                          SizedBox(width: 4),
                          _MiniGem(type: GemType.topaz),
                          SizedBox(width: 4),
                          _MiniGem(type: GemType.amethyst),
                          SizedBox(width: 4),
                          _MiniGem(type: GemType.sapphire),
                          SizedBox(width: 4),
                          _MiniGem(type: GemType.emerald),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniGem extends StatelessWidget {
  const _MiniGem({required this.type});

  final GemType type;

  @override
  Widget build(BuildContext context) {
    final st = GemStyles.of(type);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [st.light, st.base, st.dark],
          stops: const [0.0, 0.5, 1.0],
        ),
        boxShadow: [
          BoxShadow(color: st.base.withValues(alpha: 0.7), blurRadius: 6),
        ],
      ),
    );
  }
}
