// lib/screens/favorites_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cafe.dart';
import '../services/cafe_service.dart';
import '../theme/app_theme.dart';
import '../widgets/cafe_card.dart';
import 'detail_screen.dart';
import 'home_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});
  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _service = CafeService();
  List<Cafe> _allCafes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _service.getCafes();
      if (mounted) setState(() { _allCafes = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: ValueListenableBuilder<Set<int>>(
          valueListenable: favoritesNotifier,
          builder: (_, favIds, __) {
            final favCafes = _allCafes.where((c) => favIds.contains(c.id)).toList();

            return CustomScrollView(
              slivers: [
                // ── Header ──
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tersimpan 🔖',
                            style: GoogleFonts.dmSans(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: textPri,
                                letterSpacing: -0.5)),
                        const SizedBox(height: 4),
                        Text(
                          favCafes.isEmpty
                              ? 'Simpan cafe favoritmu di sini'
                              : '${favCafes.length} cafe tersimpan',
                          style: GoogleFonts.dmSans(fontSize: 13, color: textSec),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Empty state ──
                if (_loading)
                  const SliverToBoxAdapter(
                    child: Center(child: Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(color: AppColors.accent),
                    )),
                  )
                else if (favCafes.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(48),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.surfaceD : AppColors.surfaceL,
                              shape: BoxShape.circle,
                              border: Border.all(color: isDark ? AppColors.borderD : AppColors.borderL),
                            ),
                            child: const Icon(
                              Icons.bookmark_outline_rounded,
                              size: 48,
                              color: AppColors.textSecL,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Belum ada cafe tersimpan',
                            style: GoogleFonts.dmSans(
                                fontSize: 16, fontWeight: FontWeight.w600, color: textPri),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ketuk ikon 🔖 pada kartu cafe\nuntuk menyimpannya di sini.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(fontSize: 13, color: textSec, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.builder(
                      itemCount: favCafes.length,
                      itemBuilder: (_, i) {
                        final c = favCafes[i];
                        return CafeCard(
                          cafe: c,
                          isFavorite: true,
                          onFavoriteToggle: () => favoritesNotifier.toggle(c.id),
                          onTap: () => Navigator.push(context, _slide(
                            DetailScreen(cafe: c, userPosition: null),
                          )),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Route _slide(Widget page) => PageRouteBuilder(
    pageBuilder: (_, a, __) => page,
    transitionsBuilder: (_, a, __, child) => SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
    transitionDuration: const Duration(milliseconds: 350),
  );
}
