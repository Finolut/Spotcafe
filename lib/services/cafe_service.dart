// lib/services/cafe_service.dart
//
// Semua komunikasi dengan Supabase dan GPS ada di sini.
// Screen tidak boleh langsung panggil Supabase — selalu lewat service ini.

import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/cafe.dart';
import '../models/category.dart';

class RouteStep {
  final String instruction;
  final double distance;
  final LatLng location;

  RouteStep({required this.instruction, required this.distance, required this.location});
}

class RouteInfo {
  final List<LatLng> points;
  final double distanceKm;
  final double durationMinutes;
  final List<RouteStep> steps;

  RouteInfo({
    required this.points, 
    required this.distanceKm, 
    required this.durationMinutes,
    this.steps = const [],
  });
}

class CafeService {
  final _db = Supabase.instance.client;

  // ----------------------------------------------------------
  // CAFES
  // ----------------------------------------------------------

  /// Ambil semua cafe (opsional: filter category)
  Future<List<Cafe>> getCafes({int? categoryId}) async {
    var query = _db.from('cafes').select();

    if (categoryId != null) {
      query = query.eq('category_id', categoryId) as dynamic;
    }

    final data = await query.order('name');
    return (data as List).map((e) => Cafe.fromJson(e)).toList();
  }

  /// Cari cafe berdasarkan kata kunci nama atau alamat
  Future<List<Cafe>> searchCafes(String keyword) async {
    final data = await _db
        .from('cafes')
        .select()
        .or('name.ilike.%$keyword%,address.ilike.%$keyword%')
        .order('name');
    return (data as List).map((e) => Cafe.fromJson(e)).toList();
  }

  /// Ambil detail satu cafe
  Future<Cafe> getCafeById(int id) async {
    final data = await _db.from('cafes').select().eq('id', id).single();
    return Cafe.fromJson(data);
  }

  /// Tambah cafe baru
  Future<Cafe> insertCafe({
    required int    categoryId,
    required String name,
    required String address,
    String?         description,
    required double lat,
    required double lng,
    String?         openHours,
    String?         photoUrl,
    double          rating = 4.0,
    List<String>    photos = const [],
    String?         kecamatan,
    int?            priceStart,
    int?            priceEnd,
    String?         phone,
  }) async {
    final response = await _db.from('cafes').insert({
      'category_id': categoryId,
      'name':        name,
      'address':     address,
      'description': description?.isNotEmpty == true ? description : null,
      'lat':         lat,
      'lng':         lng,
      'open_hours':  openHours?.isNotEmpty   == true ? openHours  : null,
      'photo_url':   photoUrl?.isNotEmpty    == true ? photoUrl   : null,
      'rating':      rating.clamp(0.0, 5.0),
      'photos':      photos,
      'kecamatan':   kecamatan?.isNotEmpty   == true ? kecamatan  : null,
      'price_start': priceStart,
      'price_end':   priceEnd,
      'phone':       phone?.isNotEmpty       == true ? phone      : null,
    }).select().single();
    return Cafe.fromJson(response);
  }

  /// Update data cafe
  Future<void> updateCafe(int id, Map<String, dynamic> data) async {
    // Validasi data null/kosong untuk menghindari error tipe
    final updates = Map<String, dynamic>.from(data);
    
    // Pastikan string kosong diubah jadi null untuk kolom non-wajib
    for (final key in updates.keys) {
      if (updates[key] is String && (updates[key] as String).trim().isEmpty) {
        updates[key] = null;
      }
    }

    await _db.from('cafes').update(updates).eq('id', id);
  }

  // ----------------------------------------------------------
  // CATEGORIES
  // ----------------------------------------------------------

  Future<List<Category>> getCategories() async {
    final data = await _db.from('categories').select().order('id');
    return (data as List).map((e) => Category.fromJson(e)).toList();
  }

  // ----------------------------------------------------------
  // GPS
  // ----------------------------------------------------------

  /// Minta izin GPS dan ambil lokasi user sekarang
  Future<Position?> getUserLocation() async {
    // Cek apakah GPS aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    // Cek & minta izin
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// Hitung jarak user ke cafe, return label "450 m" atau "1.2 km"
  String formatDistance(Position userPos, Cafe cafe) {
    final meters = Geolocator.distanceBetween(
      userPos.latitude,
      userPos.longitude,
      cafe.lat,
      cafe.lng,
    );
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  // ----------------------------------------------------------
  // ROUTING — buka Google Maps ke koordinat cafe
  // ----------------------------------------------------------

  Future<void> openRoute(Cafe cafe) async {
    // Format: buka Google Maps navigasi ke lat,lng
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${cafe.lat},${cafe.lng}&travelmode=driving',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// Alternatif: buka di Waze
  Future<void> openWaze(Cafe cafe) async {
    final uri = Uri.parse(
      'waze://?ll=${cafe.lat},${cafe.lng}&navigate=yes',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _translateInstruction(String type, String? modifier, String? name) {
    Map<String, String> typeId = {
      'turn': 'Belok',
      'new name': 'Lanjutkan ke',
      'depart': 'Berangkat',
      'arrive': 'Tiba di tujuan',
      'merge': 'Gabung',
      'on ramp': 'Masuk jalur',
      'off ramp': 'Keluar jalur',
      'fork': 'Di persimpangan',
      'end of road': 'Di ujung jalan',
      'use lane': 'Gunakan jalur',
      'continue': 'Terus lurus',
      'roundabout': 'Di bundaran',
      'rotary': 'Di putaran',
      'roundabout turn': 'Di bundaran belok',
      'notification': 'Pemberitahuan',
    };

    Map<String, String> modId = {
      'left': 'kiri',
      'right': 'kanan',
      'sharp left': 'kiri tajam',
      'sharp right': 'kanan tajam',
      'slight left': 'serong kiri',
      'slight right': 'serong kanan',
      'straight': 'lurus',
      'uturn': 'putar balik',
    };

    String text = typeId[type] ?? type;
    if (modifier != null && modId.containsKey(modifier)) {
      if (type == 'depart') {
        text += ' ke arah ${modId[modifier]}';
      } else {
        text += ' ${modId[modifier]}';
      }
    }
    
    if (name != null && name.isNotEmpty) {
      if (type == 'arrive') {
        // do nothing
      } else if (type == 'new name' || type == 'continue') {
        text += ' $name';
      } else {
        text += ' ke $name';
      }
    }
    
    // Capitalize first letter
    if (text.isNotEmpty) {
      text = text.substring(0, 1).toUpperCase() + text.substring(1);
    }
    return text;
  }

  // Ambil rute OSRM
  Future<List<RouteInfo>> getRoute(Position start, Cafe end, {String profile = 'driving'}) async {
    try {
      final url = 'http://router.project-osrm.org/route/v1/$profile/${start.longitude},${start.latitude};${end.lng},${end.lat}?geometries=geojson&overview=full&steps=true&alternatives=true';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          List<RouteInfo> allRoutes = [];
          
          for (var route in data['routes']) {
            final coords = route['geometry']['coordinates'] as List;
            final points = coords.map((c) => LatLng(c[1] as double, c[0] as double)).toList();
            
            final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0.0;
            final durationSeconds = (route['duration'] as num?)?.toDouble() ?? 0.0;
            
            List<RouteStep> parsedSteps = [];
            if (route['legs'] != null && (route['legs'] as List).isNotEmpty) {
              final leg = route['legs'][0];
              if (leg['steps'] != null) {
                for (var step in leg['steps']) {
                  final maneuver = step['maneuver'];
                  if (maneuver != null) {
                    final loc = maneuver['location'];
                    
                    String instr = _translateInstruction(
                      maneuver['type']?.toString() ?? 'continue',
                      maneuver['modifier']?.toString(),
                      step['name']?.toString(),
                    );
                    
                    parsedSteps.add(RouteStep(
                      instruction: instr,
                      distance: (step['distance'] as num?)?.toDouble() ?? 0.0,
                      location: LatLng(loc[1] as double, loc[0] as double),
                    ));
                  }
                }
              }
            }

            double finalDurationMinutes = durationSeconds / 60.0;
            if (profile == 'driving') {
              finalDurationMinutes *= 1.8; // adjust for traffic (slower)
            } else if (profile == 'bike') {
              finalDurationMinutes *= 1.2;
            } else if (profile == 'foot') {
              finalDurationMinutes = (distanceMeters / 1000.0) / 4.5 * 60.0;
            }
            
            if (finalDurationMinutes < 1.0 && distanceMeters > 0) {
              finalDurationMinutes = 1.0;
            }

            allRoutes.add(RouteInfo(
              points: points,
              distanceKm: distanceMeters / 1000.0,
              durationMinutes: finalDurationMinutes,
              steps: parsedSteps,
            ));
          }
          
          return allRoutes;
        }
      }
    } catch (e) {
      print('Route error: $e');
    }
    return [];
  }

  // ----------------------------------------------------------
  // REVIEWS
  // ----------------------------------------------------------

  /// Mengambil daftar ulasan berdasarkan ID Cafe
  Future<List<dynamic>> getReviews(int cafeId) async {
    try {
      final data = await _db
          .from('reviews')
          .select()
          .eq('cafes_id', cafeId)
          .order('created_at', ascending: false);
      return data;
    } catch (e) {
      print('Error getting reviews: $e');
      return [];
    }
  }

  /// Mengirimkan ulasan baru beserta rating dan foto (base64)
  Future<Map<String, dynamic>?> submitReview({
    required int cafeId,
    required String userId,
    required String userName,
    required int rating,
    required String comment,
    String? photoBase64,
  }) async {
    try {
      final response = await _db.from('reviews').insert({
        'cafes_id': cafeId,
        'user_id': userId,
        'user_name': userName,
        'rating': rating,
        'comment': comment,
        'photo_base64': photoBase64,
      }).select().single();
      
      // Jika ada foto, tambahkan ke galeri cafe
      if (photoBase64 != null) {
        try {
          // Ambil cafe saat ini untuk mendapatkan array photos
          final cafeData = await _db.from('cafes').select('photos').eq('id', cafeId).single();
          List<dynamic> currentPhotos = [];
          if (cafeData['photos'] != null) {
            if (cafeData['photos'] is String) {
              currentPhotos = (cafeData['photos'] as String).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
            } else if (cafeData['photos'] is List) {
              currentPhotos = List.from(cafeData['photos']);
            }
          }
          
          currentPhotos.add(photoBase64);
          
          // Update array photos di cafe
          await _db.from('cafes').update({
            'photos': currentPhotos,
          }).eq('id', cafeId);
        } catch (updateErr) {
          print('Error updating cafe photos: $updateErr');
        }
      }
      
      return response;
    } catch (e) {
      print('Error submitting review: $e');
      return null;
    }
  }
}
