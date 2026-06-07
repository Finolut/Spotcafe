// lib/widgets/cafe_card.dart
// Airbnb-style vertical card with large image

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../models/cafe.dart';
import '../theme/app_theme.dart';

class CafeCard extends StatelessWidget {
  final Cafe cafe;
  final String? distanceLabel;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;

  const CafeCard({
    super.key,
    required this.cafe,
    this.distanceLabel,
    required this.onTap,
    this.isFavorite = false,
    this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfColor = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final borderColor = isDark ? AppColors.borderD : AppColors.borderL;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: surfColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: cafe.photoUrl != null
                      ? CachedNetworkImage(
                          imageUrl: cafe.photoUrl!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _shimmerBox(),
                          errorWidget: (_, __, ___) => _placeholderBox(isDark),
                        )
                      : _placeholderBox(isDark),
                ),
                // Save button
                if (onFavoriteToggle != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: _FavButton(
                      isFav: isFavorite,
                      onTap: onFavoriteToggle!,
                    ),
                  ),
                // Distance badge
                if (distanceLabel != null)
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.near_me_rounded, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            distanceLabel!,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // ── Info ──
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cafe.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: -0.2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Rating badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.star, size: 13),
                            const SizedBox(width: 3),
                            Text(
                              cafe.rating.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimL),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textSecL),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          cafe.address,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecL),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (cafe.openHours != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded, size: 13, color: AppColors.textSecL),
                        const SizedBox(width: 3),
                        Text(
                          cafe.openHours!,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecL),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerBox() => Shimmer.fromColors(
    baseColor: Colors.grey[300]!,
    highlightColor: Colors.grey[100]!,
    child: Container(height: 180, color: Colors.white),
  );

  Widget _placeholderBox(bool isDark) => Container(
    height: 180,
    color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
    child: const Center(
      child: Icon(Icons.local_cafe_rounded, size: 48, color: AppColors.textSecL),
    ),
  );
}

// ── Compact tile for bottom sheet ─────────────────────────────────
class CafeListTile extends StatelessWidget {
  final Cafe cafe;
  final String? distanceLabel;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onFavoriteToggle;

  const CafeListTile({
    super.key,
    required this.cafe,
    this.distanceLabel,
    required this.onTap,
    this.isFavorite = false,
    this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceD : AppColors.surfaceL,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderD : AppColors.borderL,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: cafe.photoUrl != null
                  ? CachedNetworkImage(
                      imageUrl: cafe.photoUrl!,
                      width: 72, height: 72,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        width: 72, height: 72,
                        color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                      ),
                      errorWidget: (_, __, ___) => _placeholder(isDark),
                    )
                  : _placeholder(isDark),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cafe.name,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    cafe.address,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecL),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 13, color: AppColors.star),
                      const SizedBox(width: 3),
                      Text(cafe.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      if (distanceLabel != null) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.near_me_rounded, size: 13, color: AppColors.textSecL),
                        const SizedBox(width: 3),
                        Text(distanceLabel!,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecL)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Fav
            if (onFavoriteToggle != null)
              GestureDetector(
                onTap: onFavoriteToggle,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    isFavorite ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                    size: 20,
                    color: isFavorite ? AppColors.accent : AppColors.textSecL,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(bool isDark) => Container(
    width: 72, height: 72,
    color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
    child: const Icon(Icons.local_cafe_rounded, color: AppColors.textSecL),
  );
}

// ── Favorite button ───────────────────────────────────────────────
class _FavButton extends StatelessWidget {
  final bool isFav;
  final VoidCallback onTap;
  const _FavButton({required this.isFav, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(
          isFav ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
          size: 18,
          color: isFav ? AppColors.accent : AppColors.textSecL,
        ),
      ),
    );
  }
}
