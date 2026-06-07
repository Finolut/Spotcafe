// lib/utils/app_localizations.dart
import 'package:flutter/material.dart';

// LocaleNotifier globally accessible
final ValueNotifier<Locale> localeNotifier = ValueNotifier(const Locale('id'));

class AppLocalizations {
  static String get(String key) {
    final lang = localeNotifier.value.languageCode;
    final map = _localizedValues[lang] ?? _localizedValues['id']!;
    return map[key] ?? key;
  }

  static const Map<String, Map<String, String>> _localizedValues = {
    'id': {
      'home': 'Beranda',
      'explore': 'Jelajahi',
      'profile': 'Profil',
      'search_cafe': 'Cari nama cafe atau alamat...',
      'categories': 'Kategori',
      'all': 'Semua',
      'nearby': 'Terdekat',
      'popular': 'Populer',
      'open': 'Buka',
      'closed': 'Tutup',
      'open_hours': 'Jam Buka',
      'direction': 'Rute',
      'share': 'Bagikan',
      'about': 'Tentang Cafe',
      'no_description': 'Belum ada deskripsi untuk cafe ini.',
      'rating_reviews': 'Rating & Ulasan',
      'no_reviews': 'Belum ada ulasan.',
      'write_review': 'Tulis Ulasan Anda',
      'your_rating': 'Rating Anda',
      'your_review': 'Ulasan Anda (opsional)',
      'submit': 'Kirim',
      'settings': 'Pengaturan',
      'dark_mode': 'Mode Gelap',
      'language': 'Bahasa',
      'admin_panel': 'Kelola Data Cafe',
      'scanner': 'Scanner Cafe',
      'logout': 'Keluar',
      'login': 'Masuk',
      'hello': 'Halo',
      'price_range': 'Harga',
      'trending': 'Trending',
      'saved': 'Tersimpan',
    },
    'en': {
      'home': 'Home',
      'explore': 'Explore',
      'profile': 'Profile',
      'search_cafe': 'Search cafe name or address...',
      'categories': 'Categories',
      'all': 'All',
      'nearby': 'Nearby',
      'popular': 'Popular',
      'open': 'Open',
      'closed': 'Closed',
      'open_hours': 'Open Hours',
      'direction': 'Direction',
      'share': 'Share',
      'about': 'About Cafe',
      'no_description': 'No description available for this cafe.',
      'rating_reviews': 'Ratings & Reviews',
      'no_reviews': 'No reviews yet.',
      'write_review': 'Write a Review',
      'your_rating': 'Your Rating',
      'your_review': 'Your Review (optional)',
      'submit': 'Submit',
      'settings': 'Settings',
      'dark_mode': 'Dark Mode',
      'language': 'Language',
      'admin_panel': 'Manage Cafe Data',
      'scanner': 'Cafe Scanner',
      'logout': 'Logout',
      'login': 'Login',
      'hello': 'Hello',
      'price_range': 'Price Range',
      'trending': 'Trending',
      'saved': 'Saved',
    }
  };
}

extension StringI18n on String {
  String get tr => AppLocalizations.get(this);
}
