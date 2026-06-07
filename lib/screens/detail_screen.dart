// lib/screens/detail_screen.dart
import 'dart:ui';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cafe.dart';
import '../models/review.dart';
import '../services/cafe_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'auth_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_localizations.dart';
import '../widgets/fullscreen_image_viewer.dart';

class DetailScreen extends StatefulWidget {
  final Cafe      cafe;
  final Position? userPosition;

  const DetailScreen({super.key, required this.cafe, this.userPosition});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  List<Review> _reviews = [];
  bool _isLoadingReviews = true;
  double _rating = 5.0;
  final _commentController = TextEditingController();
  XFile? _selectedImage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchReviews();
  }

  Future<void> _fetchReviews() async {
    try {
      final service = CafeService();
      final data = await service.getReviews(widget.cafe.id);
      if (mounted) {
        setState(() {
          _reviews = data.map((e) => Review.fromJson(e)).toList();
          _isLoadingReviews = false;
        });
      }
    } catch (e) {
      print('Error parsing reviews: $e');
      if (mounted) {
        setState(() {
          _isLoadingReviews = false;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = pickedFile;
      });
    }
  }

  Future<void> _submitReview() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
      return;
    }
    
    final comment = _commentController.text.trim();
    if (comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Komentar tidak boleh kosong')));
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    String? base64Image;
    if (_selectedImage != null) {
      final bytes = await File(_selectedImage!.path).readAsBytes();
      base64Image = base64Encode(bytes);
    }

    final service = CafeService();
    final userName = user.userMetadata?['full_name'] ?? user.email?.split('@')[0] ?? 'User';

    final result = await service.submitReview(
      cafeId: widget.cafe.id,
      userId: user.id,
      userName: userName,
      rating: _rating.toInt(),
      comment: comment,
      photoBase64: base64Image,
    );

    if (mounted) {
      setState(() {
        _isSubmitting = false;
        if (result != null) {
          _reviews.insert(0, Review.fromJson(result));
          _commentController.clear();
          _selectedImage = null;
          _rating = 5.0;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ulasan berhasil ditambahkan!')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengirim ulasan.')));
        }
      });
    }
  }
  Widget _buildPhotoWidget(String photoStr, {BoxFit fit = BoxFit.cover, double? width, double? height, bool isDark = false}) {
    if (photoStr.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: photoStr,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => Container(
          width: width,
          height: height,
          color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
          child: width != null && width <= 150 
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2)) 
              : null,
        ),
        errorWidget: (_, __, ___) => _heroFallback(isDark),
      );
    } else {
      try {
        return Image.memory(
          base64Decode(photoStr),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _heroFallback(isDark),
        );
      } catch (e) {
        return _heroFallback(isDark);
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cafe = widget.cafe;
    final service  = CafeService();
    final distance = widget.userPosition != null ? service.formatDistance(widget.userPosition!, cafe) : null;
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final currentPhotoPage = ValueNotifier<int>(0);
    final surface  = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final textSec  = isDark ? AppColors.textSecD : AppColors.textSecL;
    final textPri  = isDark ? AppColors.textPrimD : AppColors.textPrimL;

    final List<String> allPhotos = [];
    if (cafe.photoUrl != null && cafe.photoUrl!.isNotEmpty) {
      allPhotos.add(cafe.photoUrl!);
    }
    allPhotos.addAll(cafe.photos.where((p) => p.isNotEmpty));

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          // ── Hero image SliverAppBar ──────────────────────────
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: surface,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _GlassButton(
                child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                onTap: () => Navigator.pop(context),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: ValueListenableBuilder<Set<int>>(
                  valueListenable: favoritesNotifier,
                  builder: (_, favs, __) => _GlassButton(
                    child: Icon(
                      favs.contains(cafe.id)
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      size: 20,
                      color: favs.contains(cafe.id) ? AppColors.accent : null,
                    ),
                    onTap: () => favoritesNotifier.toggle(cafe.id),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Photo Carousel
                  allPhotos.isNotEmpty
                      ? PageView.builder(
                          onPageChanged: (index) => currentPhotoPage.value = index,
                          itemCount: allPhotos.length,
                          itemBuilder: (ctx, index) {
                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => FullScreenImageViewer(
                                      imageUrl: allPhotos[index].startsWith('http') ? allPhotos[index] : null,
                                      base64Image: !allPhotos[index].startsWith('http') ? allPhotos[index] : null,
                                    ),
                                  ),
                                );
                              },
                              child: _buildPhotoWidget(allPhotos[index], fit: BoxFit.cover, isDark: isDark),
                            );
                          },
                        )
                      : _heroFallback(isDark),

                  // Gradient overlay
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.65),
                        ],
                        stops: const [0.4, 1.0],
                      ),
                    ),
                  ),

                  // Page Counter Badge
                  if (allPhotos.length > 1)
                    Positioned(
                      right: 20,
                      bottom: 60, // positioned elegantly above the title
                      child: ValueListenableBuilder<int>(
                        valueListenable: currentPhotoPage,
                        builder: (_, page, __) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white.withOpacity(0.15), width: 0.5),
                                ),
                                child: Text(
                                  '${page + 1} / ${allPhotos.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                  // Name on photo
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Text(
                      cafe.name,
                      style: GoogleFonts.dmSans(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                        shadows: [Shadow(color: Colors.black.withOpacity(0.4), blurRadius: 8)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Body ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Quick info badges Wrap ──
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Rating
                      _InfoBadge(
                        icon: Icons.star_rounded,
                        iconColor: AppColors.star,
                        label: cafe.rating.toStringAsFixed(1),
                        isDark: isDark,
                      ),
                      // Distance
                      if (distance != null)
                        _InfoBadge(
                          icon: Icons.near_me_rounded,
                          iconColor: AppColors.accent,
                          label: distance,
                          isDark: isDark,
                        ),
                      // Kecamatan
                      if (cafe.kecamatan != null && cafe.kecamatan!.isNotEmpty)
                        _InfoBadge(
                          icon: Icons.location_city_rounded,
                          iconColor: Colors.amber.shade700,
                          label: cafe.kecamatan!,
                          isDark: isDark,
                        ),
                      // Open hours
                      if (cafe.openHours != null)
                        _InfoBadge(
                          icon: Icons.access_time_rounded,
                          iconColor: AppColors.success,
                          label: cafe.openHours!,
                          isDark: isDark,
                        ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Rating stars ──
                  RatingBarIndicator(
                    rating: cafe.rating,
                    itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.star),
                    itemSize: 22,
                    itemCount: 5,
                    unratedColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${cafe.rating} / 5.0 berdasarkan ulasan',
                    style: GoogleFonts.dmSans(fontSize: 12, color: textSec),
                  ),

                  const SizedBox(height: 24),
                  _Divider(isDark: isDark),
                  const SizedBox(height: 20),

                  // ── Kisaran Harga ──
                  if (cafe.priceStart != null) ...[
                    _SectionLabel(label: 'price_range'.tr, isDark: isDark),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.sell_rounded, size: 18, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          cafe.priceEnd != null
                              ? 'Rp ${_formatPrice(cafe.priceStart!)} - Rp ${_formatPrice(cafe.priceEnd!)}'
                              : 'Rp ${_formatPrice(cafe.priceStart!)} +',
                          style: GoogleFonts.dmSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.green.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _Divider(isDark: isDark),
                    const SizedBox(height: 20),
                  ],

                  // ── Kontak Telepon ──
                  if (cafe.phone != null && cafe.phone!.isNotEmpty) ...[
                    _SectionLabel(label: 'Hubungi Cafe', isDark: isDark),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.phone_rounded, size: 18, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            cafe.phone!,
                            style: GoogleFonts.dmSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textPri,
                            ),
                          ),
                        ),
                        // Hubungi Button
                        InkWell(
                          onTap: () async {
                            final uri = Uri.parse('tel:${cafe.phone}');
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.call_rounded, size: 14, color: AppColors.accent),
                                const SizedBox(width: 6),
                                Text(
                                  'Hubungi',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _Divider(isDark: isDark),
                    const SizedBox(height: 20),
                  ],

                  // ── Address ──
                  _SectionLabel(label: 'Alamat', isDark: isDark),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_rounded, size: 18, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(cafe.address,
                            style: GoogleFonts.dmSans(fontSize: 14, color: textPri, height: 1.5)),
                      ),
                    ],
                  ),

                  if (cafe.description != null) ...[
                    const SizedBox(height: 20),
                    _Divider(isDark: isDark),
                    const SizedBox(height: 20),
                    _SectionLabel(label: 'about'.tr, isDark: isDark),
                    const SizedBox(height: 8),
                    Text(
                      cafe.description!,
                      style: GoogleFonts.dmSans(fontSize: 14, color: textPri, height: 1.65),
                    ),
                  ],

                  // ── Foto-foto Cafe ──
                  if (cafe.photos.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _Divider(isDark: isDark),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _SectionLabel(label: 'Foto Cafe', isDark: isDark),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${cafe.photos.length} foto',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 140,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: cafe.photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (ctx, i) {
                          return GestureDetector(
                            onTap: () {
                              // Full screen photo viewer
                              showDialog(
                                context: ctx,
                                builder: (_) => Dialog(
                                  insetPadding: EdgeInsets.zero,
                                  backgroundColor: Colors.black,
                                  child: Stack(
                                    children: [
                                      PageView.builder(
                                        controller: PageController(initialPage: i),
                                        itemCount: cafe.photos.length,
                                        itemBuilder: (_, idx) => InteractiveViewer(
                                          child: _buildPhotoWidget(
                                            cafe.photos[idx],
                                            fit: BoxFit.contain,
                                            isDark: isDark,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 40,
                                        right: 16,
                                        child: GestureDetector(
                                          onTap: () => Navigator.pop(ctx),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(0.5),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.close_rounded, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: _buildPhotoWidget(
                                cafe.photos[i],
                                width: 140,
                                height: 140,
                                fit: BoxFit.cover,
                                isDark: isDark,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),
                  _Divider(isDark: isDark),
                  const SizedBox(height: 24),

                  // ── Action buttons ──
                  _SectionLabel(label: 'Navigasi', isDark: isDark),
                  const SizedBox(height: 12),

                  // Primary: Navigasi
                  _ActionBtn(
                    icon: Icons.navigation_rounded,
                    label: 'Navigasi ke Rute',
                    isPrimary: true,
                    onTap: () {
                      navigateRequestNotifier.value = cafe;
                      Navigator.popUntil(context, (route) => route.isFirst);
                    },
                  ),


                  const SizedBox(height: 40),

                  // ── Ulasan (Reviews) ──
                  _SectionLabel(label: 'rating_reviews'.tr, isDark: isDark),
                  const SizedBox(height: 16),
                  
                  if (_isLoadingReviews)
                    const Center(child: CircularProgressIndicator())
                  else if (_reviews.isEmpty)
                    Center(
                      child: Text(
                        'Belum ada ulasan. Jadilah yang pertama!',
                        style: GoogleFonts.dmSans(color: textSec),
                      ),
                    )
                  else ...[
                    _buildRatingBreakdown(isDark, textPri, textSec),
                    const SizedBox(height: 20),
                    ..._reviews.map((rev) => Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                backgroundColor: isDark ? AppColors.surfaceVarD : Colors.grey.shade200,
                                child: Text(
                                  rev.userName.isNotEmpty ? rev.userName[0].toUpperCase() : 'U', 
                                  style: GoogleFonts.dmSans(color: textSec, fontWeight: FontWeight.bold)
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rev.userName, style: GoogleFonts.dmSans(fontWeight: FontWeight.bold, color: textPri)),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        RatingBarIndicator(
                                          rating: rev.rating.toDouble(),
                                          itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.star),
                                          itemSize: 14,
                                          itemCount: 5,
                                          unratedColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                                        ),
                                        const SizedBox(width: 8),
                                        Text('${rev.createdAt.day}/${rev.createdAt.month}/${rev.createdAt.year}', style: GoogleFonts.dmSans(fontSize: 12, color: textSec)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(rev.comment, style: GoogleFonts.dmSans(fontSize: 13, color: textPri, height: 1.4)),
                                    if (rev.photoBase64 != null && rev.photoBase64!.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => FullScreenImageViewer(
                                                base64Image: rev.photoBase64,
                                              ),
                                            ),
                                          );
                                        },
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.memory(
                                            base64Decode(rev.photoBase64!),
                                            width: 120,
                                            height: 120,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      )
                                    ],
                                  ],
                                ),
                              )
                            ],
                          ),
                        )),
                  ],

                  const SizedBox(height: 20),
                  _Divider(isDark: isDark),
                  const SizedBox(height: 20),
                  
                  // ── Tulis Ulasan Form ──
                  _SectionLabel(label: 'write_review'.tr, isDark: isDark),
                  const SizedBox(height: 12),
                  RatingBar.builder(
                    initialRating: _rating,
                    minRating: 1,
                    direction: Axis.horizontal,
                    allowHalfRating: false,
                    itemCount: 5,
                    itemSize: 28,
                    unratedColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                    itemBuilder: (context, _) => const Icon(
                      Icons.star_rounded,
                      color: AppColors.star,
                    ),
                    onRatingUpdate: (rating) {
                      setState(() {
                        _rating = rating;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _commentController,
                    maxLines: 3,
                    style: GoogleFonts.dmSans(color: textPri, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Bagaimana pengalaman Anda di sini?',
                      hintStyle: GoogleFonts.dmSans(color: textSec, fontSize: 14),
                      filled: true,
                      fillColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_selectedImage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_selectedImage!.path),
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedImage = null;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.photo_library_rounded, size: 18, color: textPri),
                              const SizedBox(width: 8),
                              Text(
                                _selectedImage == null ? 'Tambah Foto' : 'Foto Dipilih',
                                style: GoogleFonts.dmSans(color: textPri, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionBtn(
                          icon: Icons.send_rounded,
                          label: _isSubmitting ? 'Mengirim...' : 'Kirim Ulasan',
                          isPrimary: true,
                          onTap: _isSubmitting ? () {} : _submitReview,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFallback(bool isDark) => Container(
    color: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
    child: const Center(
      child: Icon(Icons.local_cafe_rounded, size: 72, color: AppColors.textSecL),
    ),
  );

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      if (count > 0 && count % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
      count++;
    }
    return buffer.toString().split('').reversed.join('');
  }

  Widget _buildRatingBreakdown(bool isDark, Color textPri, Color textSec) {
    if (_reviews.isEmpty) return const SizedBox.shrink();
    
    int total = _reviews.length;
    List<int> counts = [0, 0, 0, 0, 0]; // 1 to 5 stars
    double sum = 0;

    for (var r in _reviews) {
      if (r.rating >= 1 && r.rating <= 5) {
        counts[r.rating - 1]++;
      }
      sum += r.rating;
    }
    
    double avg = sum / total;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          children: [
            Text(
              avg.toStringAsFixed(1),
              style: GoogleFonts.dmSans(fontSize: 40, fontWeight: FontWeight.bold, color: textPri),
            ),
            RatingBarIndicator(
              rating: avg,
              itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppColors.star),
              itemSize: 16,
              itemCount: 5,
              unratedColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
            ),
            const SizedBox(height: 4),
            Text(
              '$total ulasan',
              style: GoogleFonts.dmSans(fontSize: 12, color: textSec),
            ),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: List.generate(5, (index) {
              int star = 5 - index;
              int count = counts[star - 1];
              double percent = total > 0 ? count / total : 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: Row(
                  children: [
                    Text(
                      '$star',
                      style: GoogleFonts.dmSans(fontSize: 12, color: textSec, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.star_rounded, size: 12, color: AppColors.textSecL),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent,
                          minHeight: 6,
                          backgroundColor: isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.star),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

// ─── Glass back/bookmark button ──────────────────────────────────
class _GlassButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _GlassButton({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.5)),
            ),
            child: DefaultTextStyle(
              style: const TextStyle(color: AppColors.textPrimL),
              child: IconTheme(
                data: const IconThemeData(color: AppColors.textPrimL),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Info badge ───────────────────────────────────────────────────
class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool isDark;
  const _InfoBadge({required this.icon, required this.iconColor, required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceD : AppColors.surfaceL,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderD : AppColors.borderL),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.dmSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimD : AppColors.textPrimL)),
        ],
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDark;
  const _SectionLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: isDark ? AppColors.textSecD : AppColors.textSecL));
  }
}

// ─── Divider ──────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  final bool isDark;
  const _Divider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      color: isDark ? AppColors.borderD : AppColors.borderL,
    );
  }
}

// ─── Action button ────────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final bool isDark;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.icon, required this.label,
    required this.isPrimary, this.isDark = false, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPrimary ? AppColors.accent : (isDark ? AppColors.borderD : AppColors.borderL),
            width: isPrimary ? 0 : 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: isPrimary ? Colors.white : AppColors.accent),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isPrimary ? Colors.white : AppColors.accent)),
          ],
        ),
      ),
    );
  }
}
