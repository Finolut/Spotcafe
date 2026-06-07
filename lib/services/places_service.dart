// lib/services/places_service.dart
//
// Scanner Cafe GRATIS — tanpa API key berbayar.
// Alur:
//   1. Parse URL Google Maps → ambil nama + koordinat
//   2. Nominatim (OSM) → dapatkan alamat lengkap
//   3. Overpass API  → jam buka, kategori, info tambahan
//
// Foto: admin copy URL foto dari Google Maps browser (klik kanan foto → Copy image address)

import 'dart:convert';
import 'package:http/http.dart' as http;

class ScannedCafeData {
  final String  name;
  final String  address;
  final double  lat;
  final double  lng;
  final String? openHours;
  final String? description;
  final String? photoUrl;
  final double  rating;
  final int?    categoryId;
  final String? phone;

  ScannedCafeData({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.openHours,
    this.description,
    this.photoUrl,
    this.rating = 4.0,
    this.categoryId,
    this.phone,
  });
}

class PlacesService {
  static const _nominatimBase = 'https://nominatim.openstreetmap.org';
  static const _overpassBase  = 'https://overpass-api.de/api/interpreter';

  // Header wajib untuk Nominatim (User-Agent required)
  static const _headers = {
    'User-Agent': 'SpotCafe-App/1.0 (spotcafe@students.unair.ac.id)',
    'Accept-Language': 'id,en',
  };

  // ── Utility: ikuti redirect short URL ────────────────────────────
  Future<String> _followRedirect(String url) async {
    try {
      final client = http.Client();
      var currentUrl = url;
      for (int i = 0; i < 5; i++) {
        final req = http.Request('GET', Uri.parse(currentUrl))..followRedirects = false;
        req.headers.addAll(_headers);
        final resp = await client.send(req).timeout(const Duration(seconds: 10));
        
        if (resp.isRedirect) {
          final location = resp.headers['location'];
          if (location != null) {
            currentUrl = location;
            if (currentUrl.contains('@')) break;
          } else {
            break;
          }
        } else {
          break;
        }
      }
      client.close();
      return currentUrl;
    } catch (_) {
      return url;
    }
  }

  // ── Parse URL Google Maps ─────────────────────────────────────────
  Future<({String? name, double? lat, double? lng})> parseGoogleMapsUrl(String rawUrl) async {
    String url = rawUrl.trim();

    // Ikuti redirect kalau URL pendek (maps.app.goo.gl atau goo.gl)
    if (url.contains('goo.gl') || url.contains('maps.app')) {
      url = await _followRedirect(url);
    }

    String? name;
    double? lat;
    double? lng;

    // Format: /maps/place/NAME/@LAT,LNG,ZOOMz
    final placeRegex = RegExp(
      r'/maps/place/([^/@?]+)(?:/@([-\d.]+),([-\d.]+))?',
    );
    final placeMatch = placeRegex.firstMatch(url);
    if (placeMatch != null) {
      name = Uri.decodeComponent(placeMatch.group(1)!.replaceAll('+', ' '));
      if (placeMatch.group(2) != null) {
        lat = double.tryParse(placeMatch.group(2)!);
        lng = double.tryParse(placeMatch.group(3)!);
      }
    }

    // Format: @LAT,LNG anywhere in URL
    if (lat == null) {
      final coordRegex = RegExp(r'@([-\d.]+),([-\d.]+)');
      final coordMatch = coordRegex.firstMatch(url);
      if (coordMatch != null) {
        lat = double.tryParse(coordMatch.group(1)!);
        lng = double.tryParse(coordMatch.group(2)!);
      }
    }

    // Format: ?q=NAME&ll=LAT,LNG
    if (name == null) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        name = uri.queryParameters['q'];
      }
    }

    return (name: name, lat: lat, lng: lng);
  }

  // ── Nominatim: reverse geocoding koordinat → alamat ──────────────
  Future<Map<String, dynamic>?> _reverseGeocode(double lat, double lng) async {
    try {
      final uri = Uri.parse(
        '$_nominatimBase/reverse?lat=$lat&lon=$lng&format=jsonv2&addressdetails=1',
      );
      final resp = await http.get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        return jsonDecode(resp.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  // ── Nominatim: search nama → koordinat + alamat ───────────────────
  Future<List<Map<String, dynamic>>> _searchByName(String name, {String? city = 'Surabaya'}) async {
    try {
      final query = city != null ? '$name, $city' : name;
      final uri = Uri.parse(
        '$_nominatimBase/search?q=${Uri.encodeComponent(query)}&format=jsonv2&addressdetails=1&limit=5',
      );
      final resp = await http.get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List;
        return list.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return [];
  }

  // ── Overpass API: ambil detail OSM di sekitar koordinat ──────────
  Future<Map<String, dynamic>?> _queryOverpass(double lat, double lng, {double radius = 80}) async {
    // Query cari cafe / restoran dalam radius meter dari titik
    final query = '''
[out:json][timeout:10];
(
  node["amenity"~"cafe|restaurant|bar|fast_food"](around:$radius,$lat,$lng);
  way["amenity"~"cafe|restaurant|bar|fast_food"](around:$radius,$lat,$lng);
);
out body center 5;
''';
    try {
      final resp = await http.post(
        Uri.parse(_overpassBase),
        body: {'data': query},
        headers: {'User-Agent': 'SpotCafe-App/1.0'},
      ).timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final elements = (data['elements'] as List?) ?? [];
        if (elements.isNotEmpty) {
          return elements.first as Map<String, dynamic>;
        }
      }
    } catch (_) {}
    return null;
  }

  // ── Format jam buka dari OSM ──────────────────────────────────────
  String? _parseOpeningHours(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    // OSM format: "Mo-Su 08:00-22:00" → kita return as-is atau prettify
    // Contoh: "Mo-Fr 08:00-17:00; Sa 09:00-13:00"
    return raw.replaceAll('Mo', 'Sen').replaceAll('Tu', 'Sel')
        .replaceAll('We', 'Rab').replaceAll('Th', 'Kam')
        .replaceAll('Fr', 'Jum').replaceAll('Sa', 'Sab')
        .replaceAll('Su', 'Min').replaceAll('PH', 'Libur');
  }

  // ── Map tipe OSM amenity → categoryId SpotCafe ───────────────────
  int? _mapCategory(String? amenity, String? name) {
    if (amenity == null) return null;
    switch (amenity) {
      case 'cafe':       return 4;  // Specialty Coffee (default cafe)
      case 'restaurant': return 5;  // Bistro & Modern
      case 'bar':        return 8;  // Rooftop & View
      case 'fast_food':  return 10; // Mall & Grab-and-go
      default:           return 4;
    }
  }

  // ── Format alamat dari hasil Nominatim ───────────────────────────
  String _formatAddress(Map<String, dynamic> geo) {
    final addr = geo['address'] as Map<String, dynamic>? ?? {};
    final parts = <String>[];

    // Coba ambil jalan dulu
    final road = addr['road'] ?? addr['pedestrian'] ?? addr['path'];
    if (road != null) parts.add('Jl. $road');

    // Nomor rumah
    final houseNum = addr['house_number'];
    if (houseNum != null && parts.isNotEmpty) {
      parts[0] = '${parts[0]} No. $houseNum';
    }

    // Kelurahan / suburb / quarter
    final suburb = addr['suburb'] ?? addr['quarter'] ?? addr['neighbourhood'];
    if (suburb != null) parts.add(suburb);

    // Kota
    final city = addr['city'] ?? addr['town'] ?? addr['municipality'];
    if (city != null) parts.add(city);

    if (parts.isEmpty) return geo['display_name'] as String? ?? '';
    return parts.join(', ');
  }

  // ── Main: Scan cafe dari URL Google Maps (GRATIS) ─────────────────
  Future<ScannedCafeData?> scanFromGoogleMapsUrl(String url) async {
    // 1. Parse URL
    final parsed = await parseGoogleMapsUrl(url);
    String? name = parsed.name;
    double? lat  = parsed.lat;
    double? lng  = parsed.lng;

    // 2. Kalau tidak ada koordinat tapi ada nama → search Nominatim
    if ((lat == null || lng == null) && name != null) {
      final results = await _searchByName(name);
      if (results.isNotEmpty) {
        lat = double.tryParse(results.first['lat'] as String? ?? '');
        lng = double.tryParse(results.first['lon'] as String? ?? '');
      }
    }

    if (lat == null || lng == null) return null;

    // 3. Reverse geocode untuk alamat
    final geoData = await _reverseGeocode(lat, lng);
    final address = geoData != null ? _formatAddress(geoData) : '';

    // 4. Query Overpass untuk data detail (jam buka, kategori)
    final osmData = await _queryOverpass(lat, lng);
    final osmTags  = osmData?['tags'] as Map<String, dynamic>? ?? {};

    // Ambil nama dari OSM kalau URL tidak punya
    final osmName = osmTags['name'] as String? ?? osmTags['name:id'] as String?;
    name = name ?? osmName ?? 'Cafe Baru';

    // Jam buka dari OSM
    final openHours = _parseOpeningHours(osmTags['opening_hours'] as String?);

    // Kategori
    final amenity = osmTags['amenity'] as String?;
    final catId   = _mapCategory(amenity, name);

    // Deskripsi dari OSM atau generate
    final desc = osmTags['description'] as String?
        ?? osmTags['description:id'] as String?
        ?? 'Cafe di Surabaya.';

    // Website / Instagram
    // final website = osmTags['website'] as String? ?? osmTags['contact:website'] as String?;
    final phone = osmTags['phone'] as String? ?? osmTags['contact:phone'] as String?;

    return ScannedCafeData(
      name:        name,
      address:     address.isNotEmpty ? address : (geoData?['display_name'] as String? ?? ''),
      lat:         lat,
      lng:         lng,
      openHours:   openHours,
      description: desc != 'Cafe di Surabaya.' ? desc : null,
      photoUrl:    null, // harus diisi manual oleh admin
      rating:      4.0,
      categoryId:  catId,
      phone:       phone,
    );
  }

  // ── Search cafe langsung dari nama (tanpa URL) ────────────────────
  Future<ScannedCafeData?> scanFromName(String cafeName) async {
    final results = await _searchByName(cafeName);
    if (results.isEmpty) return null;

    final first = results.first;
    final lat   = double.tryParse(first['lat'] as String? ?? '');
    final lng   = double.tryParse(first['lon'] as String? ?? '');
    if (lat == null || lng == null) return null;

    final geoData = await _reverseGeocode(lat, lng);
    final address = geoData != null ? _formatAddress(geoData) : first['display_name'] as String? ?? '';

    final osmData = await _queryOverpass(lat, lng);
    final osmTags = osmData?['tags'] as Map<String, dynamic>? ?? {};

    final openHours = _parseOpeningHours(osmTags['opening_hours'] as String?);
    final amenity   = osmTags['amenity'] as String?;
    final catId     = _mapCategory(amenity, cafeName);
    final phone     = osmTags['phone'] as String? ?? osmTags['contact:phone'] as String?;

    return ScannedCafeData(
      name:       cafeName,
      address:    address,
      lat:        lat,
      lng:        lng,
      openHours:  openHours,
      rating:     4.0,
      categoryId: catId,
      phone:      phone,
    );
  }
}
