// lib/screens/explore_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../models/cafe.dart';
import '../models/category.dart';
import '../services/cafe_service.dart';
import '../theme/app_theme.dart';
import '../widgets/cafe_card.dart';
import 'detail_screen.dart';
import 'home_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _service = CafeService();

  final _search  = TextEditingController();

  List<Cafe>     _cafes      = [];
  List<Category> _categories = [];
  int?           _selectedCat;
  bool           _loading    = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _doSearch(String q) async {
    if (q.isEmpty) { _load(catId: _selectedCat); return; }
    setState(() => _loading = true);
    try {
      final r = await _service.searchCafes(q);
      if (mounted) setState(() { _cafes = r; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadCats();
  }

  Future<void> _load({int? catId}) async {
    setState(() => _loading = true);
    try {
      final data = await _service.getCafes(categoryId: catId);
      if (mounted) setState(() { _cafes = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadCats() async {
    try {
      final cats = await _service.getCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trending Cafe ☕',
                        style: GoogleFonts.dmSans(
                            fontSize: 24, fontWeight: FontWeight.w700, color: textPri, letterSpacing: -0.5)),
                    const SizedBox(height: 4),
                    Text('Cafe paling populer di Surabaya saat ini',
                        style: GoogleFonts.dmSans(fontSize: 13, color: textSec)),
                    const SizedBox(height: 20),
                    // Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceD : AppColors.surfaceL,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? AppColors.borderD : AppColors.borderL),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
                        ],
                      ),
                      child: TextField(
                        controller: _search,
                        onChanged: _doSearch,
                        style: GoogleFonts.dmSans(fontSize: 14, color: textPri),
                        decoration: InputDecoration(
                          hintText: 'Cari semua cafe...',
                          hintStyle: GoogleFonts.dmSans(fontSize: 14, color: textSec),
                          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecL, size: 20),
                          suffixIcon: _search.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  color: textSec,
                                  onPressed: () {
                                    _search.clear();
                                    _doSearch('');
                                  },
                                )
                              : null,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // ── Category filter ──
            if (_categories.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categories.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) {
                        return _Chip(
                          label: 'Semua',
                          selected: _selectedCat == null,
                          onTap: () { setState(() => _selectedCat = null); _load(); },
                          isDark: isDark,
                        );
                      }
                      final cat = _categories[i - 1];
                      return _Chip(
                        icon: cat.icon,
                        label: cat.name,
                        selected: _selectedCat == cat.id,
                        onTap: () { setState(() => _selectedCat = cat.id); _load(catId: cat.id); },
                        isDark: isDark,
                      );
                    },
                  ),
                ),
              ),

            SliverToBoxAdapter(child: SizedBox(height: 20)),

            // ── Trending section header ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_fire_department_rounded, size: 14, color: Colors.white),
                          const SizedBox(width: 4),
                          Text('Hot Right Now', style: GoogleFonts.dmSans(
                              fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text('${_cafes.length} cafe', style: GoogleFonts.dmSans(fontSize: 13, color: textSec)),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(child: SizedBox(height: 16)),

            // ── Cafe grid / list ──
            if (_loading)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: 4,
                  itemBuilder: (_, __) => _ShimmerCard(isDark: isDark),
                ),
              )
            else if (_cafes.isEmpty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(48),
                    child: Column(
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textSecL),
                        const SizedBox(height: 12),
                        Text('Tidak ada cafe ditemukan',
                            style: GoogleFonts.dmSans(color: textSec)),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: _cafes.length,
                  itemBuilder: (_, i) {
                    final c = _cafes[i];
                    return ValueListenableBuilder<Set<int>>(
                      valueListenable: favoritesNotifier,
                      builder: (_, favs, __) => CafeCard(
                        cafe: c,
                        isFavorite: favs.contains(c.id),
                        onFavoriteToggle: () => favoritesNotifier.toggle(c.id),
                        onTap: () => Navigator.push(context, _slide(
                          DetailScreen(cafe: c, userPosition: null),
                        )),
                      ),
                    );
                  },
                ),
              ),
          ],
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

// ─── Shimmer loading skeleton ─────────────────────────────────────
class _ShimmerCard extends StatelessWidget {
  final bool isDark;
  const _ShimmerCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.surfaceVarD : Colors.grey[200]!,
      highlightColor: isDark ? AppColors.surfaceD : Colors.grey[100]!,
      child: Container(
        height: 240,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

// ─── Category chip ────────────────────────────────────────────────
class _Chip extends StatelessWidget {
  final String? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _Chip({this.icon, required this.label, required this.selected,
    required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : (isDark ? AppColors.surfaceD : AppColors.surfaceL),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.accent : (isDark ? AppColors.borderD : AppColors.borderL)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Text(icon!, style: const TextStyle(fontSize: 13)), const SizedBox(width: 5)],
            Text(label,
                style: GoogleFonts.dmSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : (isDark ? AppColors.textPrimD : AppColors.textPrimL))),
          ],
        ),
      ),
    );
  }
}
