// lib/models/cafe.dart

class Cafe {
  final int id;
  final int? categoryId;
  final String name;
  final String address;
  final String? description;
  final double lat;
  final double lng;
  final String? openHours;
  final String? photoUrl;
  final double rating;
  final List<String> photos;
  final String? kecamatan;
  final int? priceStart;
  final int? priceEnd;
  final String? phone;

  const Cafe({
    required this.id,
    this.categoryId,
    required this.name,
    required this.address,
    this.description,
    required this.lat,
    required this.lng,
    this.openHours,
    this.photoUrl,
    this.rating = 4.0,
    this.photos = const [],
    this.kecamatan,
    this.priceStart,
    this.priceEnd,
    this.phone,
  });

  factory Cafe.fromJson(Map<String, dynamic> json) {
    return Cafe(
      id:          json['id'] as int,
      categoryId:  json['category_id'] as int?,
      name:        json['name'] as String,
      address:     json['address'] as String,
      description: json['description'] as String?,
      lat:         (json['lat'] as num).toDouble(),
      lng:         (json['lng'] as num).toDouble(),
      openHours:   json['open_hours'] as String?,
      photoUrl:    json['img'] as String? ?? json['photo_url'] as String?,
      rating:      (json['rating'] as num?)?.toDouble() ?? 4.0,
      photos: json['photos'] != null
          ? (json['photos'] is String
              ? (json['photos'] as String).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
              : (json['photos'] as List).map((e) => e.toString()).toList())
          : [],
      kecamatan:   json['kecamatan'] as String?,
      priceStart:  json['price_start'] as int?,
      priceEnd:    json['price_end'] as int?,
      phone:       json['phone'] as String?,
    );
  }

  // Hitung jarak ke koordinat lain (meter)
  // Dipanggil setelah dapat lokasi user dari geolocator
  String distanceLabel(double userLat, double userLng) {
    // Gunakan geolocator.distanceBetween() di service layer
    // Return sudah diformat: "450 m" atau "1.2 km"
    return '';
  }
}
