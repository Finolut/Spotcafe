// lib/screens/admin_scan_screen.dart
//
// Admin Panel: Scan cafe dari URL Google Maps secara GRATIS.
// Sistem otomatis isi nama, alamat, koordinat, jam buka dari:
//   - Google Maps URL parsing
//   - Nominatim (OpenStreetMap)
//   - Overpass API
// Foto ditambahkan manual via URL (copy dari Google Maps browser).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/cafe_service.dart';
import '../services/places_service.dart';
import '../theme/app_theme.dart';

class AdminScanScreen extends StatefulWidget {
  const AdminScanScreen({super.key});
  @override
  State<AdminScanScreen> createState() => _AdminScanScreenState();
}

class _AdminScanScreenState extends State<AdminScanScreen>
    with SingleTickerProviderStateMixin {

  // ── Controllers ──────────────────────────────────────────────────
  final _urlCtrl     = TextEditingController();
  final _nameCtrl    = TextEditingController();
  final _addrCtrl    = TextEditingController();
  final _descCtrl    = TextEditingController();
  final _hoursCtrl   = TextEditingController();
  final _ratingCtrl  = TextEditingController(text: '4.0');
  final _photoCtrl   = TextEditingController(); // cover photo
  final _photoAddCtrl= TextEditingController(); // tambah foto
  final _kecamatanCtrl = TextEditingController();
  final _priceStartCtrl = TextEditingController();
  final _priceEndCtrl   = TextEditingController();
  final _phoneCtrl      = TextEditingController();

  // ── State ─────────────────────────────────────────────────────────
  final _placesService = PlacesService();
  final _cafeService   = CafeService();

  bool   _scanning  = false;
  bool   _saving    = false;
  bool   _scanned   = false;
  String? _error;
  String? _success;

  double _lat = 0;
  double _lng = 0;
  int    _selectedCat = 4;
  List<String> _photos = []; // foto tambahan (slide gallery)

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;

  // ── Category options ─────────────────────────────────────────────
  static const _categories = [
    (id: 1,  name: '🪵 Rustic & Industrial'),
    (id: 2,  name: '🌴 Tropical & Aesthetic'),
    (id: 3,  name: '🏛️ Heritage & Vintage'),
    (id: 4,  name: '☕ Specialty Coffee'),
    (id: 5,  name: '🍽️ Bistro & Modern'),
    (id: 6,  name: '🌿 Garden & Greenery'),
    (id: 7,  name: '🥐 Bakery & Pastry'),
    (id: 8,  name: '🌆 Rooftop & View'),
    (id: 9,  name: '💻 WFC Friendly'),
    (id: 10, name: '🛍️ Mall & Grab-and-go'),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _urlCtrl.dispose(); _nameCtrl.dispose(); _addrCtrl.dispose();
    _descCtrl.dispose(); _hoursCtrl.dispose(); _ratingCtrl.dispose();
    _photoCtrl.dispose(); _photoAddCtrl.dispose();
    _kecamatanCtrl.dispose(); _priceStartCtrl.dispose();
    _priceEndCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  // Kecamatan center coordinate mapping for auto-detection in Surabaya
  static const Map<String, ({double latitude, double longitude})> _kecamatanCoords = {
    'Tegalsari': (latitude: -7.2625, longitude: 112.7380),
    'Genteng': (latitude: -7.2580, longitude: 112.7420),
    'Bubutan': (latitude: -7.2480, longitude: 112.7300),
    'Simokerto': (latitude: -7.2430, longitude: 112.7560),
    
    'Gubeng': (latitude: -7.2800, longitude: 112.7550),
    'Gunung Anyar': (latitude: -7.3320, longitude: 112.7880),
    'Sukolilo': (latitude: -7.2950, longitude: 112.8020),
    'Tambaksari': (latitude: -7.2520, longitude: 112.7630),
    'Mulyorejo': (latitude: -7.2650, longitude: 112.7900),
    'Rungkut': (latitude: -7.3220, longitude: 112.7750),
    'Tenggilis Mejoyo': (latitude: -7.3180, longitude: 112.7580),
    
    'Benowo': (latitude: -7.2500, longitude: 112.6350),
    'Pakal': (latitude: -7.2350, longitude: 112.6150),
    'Asemrowo': (latitude: -7.2450, longitude: 112.6950),
    'Sukomanunggal': (latitude: -7.2620, longitude: 112.6920),
    'Tandes': (latitude: -7.2620, longitude: 112.6720),
    'Sambikerep': (latitude: -7.2800, longitude: 112.6500),
    'Lakarsantri': (latitude: -7.3100, longitude: 112.6450),
    
    'Wonokromo': (latitude: -7.2980, longitude: 112.7380),
    'Wonocolo': (latitude: -7.3150, longitude: 112.7350),
    'Wiyung': (latitude: -7.3000, longitude: 112.6850),
    'Karang Pilang': (latitude: -7.3250, longitude: 112.6900),
    'Jambangan': (latitude: -7.3150, longitude: 112.7150),
    'Gayungan': (latitude: -7.3280, longitude: 112.7280),
    'Dukuh Pakis': (latitude: -7.2850, longitude: 112.6900),
    'Sawahan': (latitude: -7.2700, longitude: 112.7200),
    
    'Bulak': (latitude: -7.2280, longitude: 112.7920),
    'Kenjeran': (latitude: -7.2200, longitude: 112.7750),
    'Semampir': (latitude: -7.2100, longitude: 112.7480),
    'Pabean Cantian': (latitude: -7.2200, longitude: 112.7350),
    'Krembangan': (latitude: -7.2300, longitude: 112.7250),
  };

  String _autoDetectKecamatan(String address, double lat, double lng) {
    final addr = address.toLowerCase();
    
    if (addr.contains('pabean cantian') || addr.contains('pabean cantikan')) {
      return 'Pabean Cantian';
    }
    if (addr.contains('karang pilang') || addr.contains('karangpilang')) {
      return 'Karang Pilang';
    }
    if (addr.contains('dukuh pakis') || addr.contains('dukuhpakis')) {
      return 'Dukuh Pakis';
    }
    if (addr.contains('tenggilis mejoyo') || addr.contains('tenggilis')) {
      return 'Tenggilis Mejoyo';
    }
    if (addr.contains('gunung anyar')) {
      return 'Gunung Anyar';
    }

    for (final entry in _kecamatanCoords.entries) {
      final keyLower = entry.key.toLowerCase();
      if (addr.contains(keyLower)) {
        return entry.key;
      }
    }

    double minDistance = double.infinity;
    String closestKec = '';
    for (final entry in _kecamatanCoords.entries) {
      final dLat = lat - entry.value.latitude;
      final dLng = lng - entry.value.longitude;
      final distance = dLat * dLat + dLng * dLng;
      if (distance < minDistance) {
        minDistance = distance;
        closestKec = entry.key;
      }
    }
    return closestKec;
  }

  // ── Scan ──────────────────────────────────────────────────────────
  Future<void> _scan() async {
    final input = _urlCtrl.text.trim();
    if (input.isEmpty) {
      setState(() => _error = 'Masukkan URL Google Maps atau nama cafe.');
      return;
    }
    setState(() { _scanning = true; _error = null; _success = null; _scanned = false; });

    try {
      ScannedCafeData? data;

      // Jika input terlihat seperti URL
      if (input.startsWith('http') || input.contains('maps.')) {
        data = await _placesService.scanFromGoogleMapsUrl(input);
      } else {
        // Anggap sebagai nama cafe
        data = await _placesService.scanFromName(input);
      }

      if (data == null) {
        setState(() {
          _error    = 'Tidak bisa membaca data dari URL ini.\n'
              'Coba paste URL lengkap dari Google Maps\n'
              'atau ketik nama cafe.';
          _scanning = false;
        });
        return;
      }

      // Isi form
      _nameCtrl.text  = data.name;
      _addrCtrl.text  = data.address;
      _descCtrl.text  = data.description ?? '';
      _hoursCtrl.text = data.openHours   ?? '';
      _ratingCtrl.text= data.rating.toStringAsFixed(1);
      _photoCtrl.text = data.photoUrl    ?? '';
      _lat            = data.lat;
      _lng            = data.lng;
      _selectedCat    = data.categoryId  ?? 4;
      _photos         = [];
      
      _kecamatanCtrl.text = _autoDetectKecamatan(data.address, data.lat, data.lng);
      _priceStartCtrl.clear();
      _priceEndCtrl.clear();
      _phoneCtrl.text = data.phone ?? '';

      setState(() { _scanning = false; _scanned = true; });
      _animCtrl.forward(from: 0);
    } catch (e) {
      setState(() {
        _error    = 'Error: $e';
        _scanning = false;
      });
    }
  }

  // ── Tambah foto ke list ───────────────────────────────────────────
  void _addPhoto() {
    final url = _photoAddCtrl.text.trim();
    if (url.isEmpty) return;
    if (!url.startsWith('http')) {
      _showSnack('URL foto harus dimulai dengan http/https', isError: true);
      return;
    }
    setState(() {
      _photos.add(url);
      _photoAddCtrl.clear();
    });
  }

  // ── Simpan ke Supabase ────────────────────────────────────────────
  Future<void> _save() async {
    if (!_scanned) return;

    final name    = _nameCtrl.text.trim();
    final address = _addrCtrl.text.trim();

    if (name.isEmpty || address.isEmpty) {
      _showSnack('Nama dan alamat wajib diisi!', isError: true);
      return;
    }
    if (_lat == 0 && _lng == 0) {
      _showSnack('Koordinat tidak valid.', isError: true);
      return;
    }

    setState(() { _saving = true; _error = null; });

    try {
      final rating = double.tryParse(_ratingCtrl.text) ?? 4.0;
      final priceStart = int.tryParse(_priceStartCtrl.text.trim());
      final priceEnd = int.tryParse(_priceEndCtrl.text.trim());

      // Gabungkan cover photo ke list photos jika belum ada
      final coverUrl = _photoCtrl.text.trim();
      final allPhotos = [
        if (coverUrl.isNotEmpty) coverUrl,
        ..._photos.where((p) => p != coverUrl),
      ];

      await _cafeService.insertCafe(
        categoryId:  _selectedCat,
        name:        name,
        address:     address,
        description: _descCtrl.text.trim(),
        lat:         _lat,
        lng:         _lng,
        openHours:   _hoursCtrl.text.trim(),
        photoUrl:    coverUrl.isNotEmpty ? coverUrl : '',
        rating:      rating.clamp(0.0, 5.0),
        photos:      allPhotos,
        kecamatan:   _kecamatanCtrl.text.trim(),
        priceStart:  priceStart,
        priceEnd:    priceEnd,
        phone:       _phoneCtrl.text.trim(),
      );

      setState(() {
        _saving  = false;
        _success = '✅ "$name" berhasil ditambahkan!';
        _scanned = false;
      });

      // Reset form
      _urlCtrl.clear(); _nameCtrl.clear(); _addrCtrl.clear();
      _descCtrl.clear(); _hoursCtrl.clear();
      _ratingCtrl.text = '4.0';
      _photoCtrl.clear(); _photos = [];
      _kecamatanCtrl.clear(); _priceStartCtrl.clear();
      _priceEndCtrl.clear(); _phoneCtrl.clear();
      _lat = 0; _lng = 0;
    } catch (e) {
      setState(() {
        _error  = 'Gagal menyimpan: $e';
        _saving = false;
      });
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : AppColors.accent,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── UI ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final border  = isDark ? AppColors.borderD  : AppColors.borderL;
    final textPri = isDark ? AppColors.textPrimD: AppColors.textPrimL;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;
    final bg      = isDark ? AppColors.bgDark   : AppColors.bgLight;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('ADMIN',
                style: GoogleFonts.dmSans(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 10),
            Text('Scanner Cafe',
              style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700, color: textPri)),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
          color: textPri,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── Info Banner ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent.withOpacity(0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 18),
                      const SizedBox(width: 8),
                      Text('Scanner Otomatis Gratis', style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w700, color: AppColors.accent, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Paste URL Google Maps → sistem baca nama, alamat, koordinat, jam buka\n'
                    '• Untuk foto: buka Google Maps di browser → klik foto → klik kanan → "Copy image address"\n'
                    '• Bisa juga ketik nama cafe saja (tanpa URL)',
                    style: GoogleFonts.dmSans(fontSize: 12, color: textSec, height: 1.6),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Input URL / Nama ─────────────────────────────────────
            _SectionTitle('🔗 URL Google Maps atau Nama Cafe', isDark),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _InputField(
                    controller: _urlCtrl,
                    hint: 'https://maps.google.com/... atau nama cafe',
                    isDark: isDark,
                    suffixIcon: _urlCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => setState(() => _urlCtrl.clear()),
                          )
                        : null,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final clip = await Clipboard.getData('text/plain');
                    if (clip?.text != null) {
                      _urlCtrl.text = clip!.text!;
                      setState(() {});
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVarD : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: const Icon(Icons.content_paste_rounded, size: 20, color: AppColors.accent),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Scan Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _scanning ? null : _scan,
                icon: _scanning
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search_rounded),
                label: Text(_scanning ? 'Sedang scan...' : 'Scan Otomatis',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),

            // ── Error / Success ──────────────────────────────────────
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: GoogleFonts.dmSans(color: Colors.red, fontSize: 13))),
                  ],
                ),
              ),
            ],

            if (_success != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, color: Colors.green, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_success!, style: GoogleFonts.dmSans(color: Colors.green, fontSize: 13))),
                  ],
                ),
              ),
            ],

            // ── Form hasil scan ──────────────────────────────────────
            if (_scanned) ...[
              const SizedBox(height: 24),
              FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Header hasil scan
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Colors.green, size: 16),
                          const SizedBox(width: 8),
                          Text('Data berhasil dibaca! Periksa dan lengkapi sebelum simpan.',
                            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Nama
                    _SectionTitle('Nama Cafe *', isDark),
                    const SizedBox(height: 8),
                    _InputField(controller: _nameCtrl, hint: 'Nama cafe', isDark: isDark),

                    const SizedBox(height: 16),

                    // Alamat
                    _SectionTitle('Alamat *', isDark),
                    const SizedBox(height: 8),
                    _InputField(controller: _addrCtrl, hint: 'Alamat lengkap', isDark: isDark, maxLines: 2),

                    const SizedBox(height: 16),

                    // Koordinat (read-only display)
                    _SectionTitle('Koordinat', isDark),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceVarD : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 16),
                          const SizedBox(width: 8),
                          Text('Lat: ${_lat.toStringAsFixed(6)},  Lng: ${_lng.toStringAsFixed(6)}',
                            style: GoogleFonts.dmSans(fontSize: 13, color: textSec, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Kategori
                    _SectionTitle('Kategori', isDark),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedCat,
                          isExpanded: true,
                          dropdownColor: surface,
                          style: GoogleFonts.dmSans(color: textPri, fontSize: 14),
                          items: _categories.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          )).toList(),
                          onChanged: (v) => setState(() => _selectedCat = v ?? 4),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Jam buka
                    _SectionTitle('Jam Buka', isDark),
                    const SizedBox(height: 8),
                    _InputField(controller: _hoursCtrl, hint: 'Contoh: 08:00 - 22:00', isDark: isDark),

                    const SizedBox(height: 16),

                    // Kecamatan
                    _SectionTitle('Kecamatan', isDark),
                    const SizedBox(height: 8),
                    _InputField(controller: _kecamatanCtrl, hint: 'Contoh: Tegalsari', isDark: isDark),

                    const SizedBox(height: 16),

                    // Harga Menu Range
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SectionTitle('Harga Mulai (Rp)', isDark),
                              const SizedBox(height: 8),
                              _InputField(
                                controller: _priceStartCtrl,
                                hint: 'Contoh: 25000',
                                isDark: isDark,
                                keyboardType: TextInputType.number,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _SectionTitle('Harga Selesai (Rp)', isDark),
                              const SizedBox(height: 8),
                              _InputField(
                                controller: _priceEndCtrl,
                                hint: 'Contoh: 50000',
                                isDark: isDark,
                                keyboardType: TextInputType.number,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // No. Telepon
                    _SectionTitle('No. Telepon Cafe', isDark),
                    const SizedBox(height: 8),
                    _InputField(
                      controller: _phoneCtrl,
                      hint: 'Contoh: 08123456789',
                      isDark: isDark,
                      keyboardType: TextInputType.phone,
                    ),

                    const SizedBox(height: 16),

                    // Rating
                    _SectionTitle('Rating (0.0 – 5.0)', isDark),
                    const SizedBox(height: 8),
                    _InputField(
                      controller: _ratingCtrl,
                      hint: '4.0',
                      isDark: isDark,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),

                    const SizedBox(height: 16),

                    // Deskripsi
                    _SectionTitle('Deskripsi', isDark),
                    const SizedBox(height: 8),
                    _InputField(controller: _descCtrl, hint: 'Deskripsi singkat cafe...', isDark: isDark, maxLines: 3),

                    const SizedBox(height: 24),

                    // ── FOTO SECTION ────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceVarD : const Color(0xFFF9F5F1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.accent.withOpacity(0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.photo_library_rounded, color: AppColors.accent, size: 18),
                              const SizedBox(width: 8),
                              Text('Foto Cafe', style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w700, color: AppColors.accent, fontSize: 14)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Cara dapat URL foto:\n'
                            '1. Buka Google Maps di browser\n'
                            '2. Klik foto cafe → klik kanan → "Copy image address"',
                            style: GoogleFonts.dmSans(fontSize: 11, color: textSec, height: 1.6),
                          ),
                          const SizedBox(height: 14),

                          // Cover photo
                          Text('Foto Utama (Cover)', style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w600, fontSize: 13, color: textPri)),
                          const SizedBox(height: 8),
                          _InputField(
                            controller: _photoCtrl,
                            hint: 'https://lh5.googleusercontent.com/...',
                            isDark: isDark,
                          ),

                          const SizedBox(height: 16),

                          // Foto tambahan
                          Text('Foto Tambahan (Galeri)', style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w600, fontSize: 13, color: textPri)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _InputField(
                                  controller: _photoAddCtrl,
                                  hint: 'https://lh5.googleusercontent.com/...',
                                  isDark: isDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: _addPhoto,
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                            ],
                          ),

                          // Daftar foto
                          if (_photos.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            ...List.generate(_photos.length, (i) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.surfaceD : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: border),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.image_rounded, color: AppColors.accent, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text('Foto ${i + 1}',
                                        style: GoogleFonts.dmSans(fontSize: 13, color: textPri, fontWeight: FontWeight.w500)),
                                    ),
                                    Text(_photos[i].length > 30
                                        ? '...${_photos[i].substring(_photos[i].length - 25)}'
                                        : _photos[i],
                                      style: GoogleFonts.dmSans(fontSize: 11, color: textSec)),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => setState(() => _photos.removeAt(i)),
                                      child: const Icon(Icons.close_rounded, size: 16, color: Colors.red),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Tombol Simpan ────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.cloud_upload_rounded),
                        label: Text(_saving ? 'Menyimpan...' : 'Simpan ke Database',
                          style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                      ),
                    ),

                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  final bool isDark;
  const _SectionTitle(this.text, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: GoogleFonts.dmSans(
      fontWeight: FontWeight.w600,
      fontSize: 13,
      color: isDark ? AppColors.textSecD : AppColors.textSecL,
      letterSpacing: 0.2,
    ));
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool isDark;
  final int maxLines;
  final TextInputType? keyboardType;
  final Widget? suffixIcon;
  final void Function(String)? onChanged;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.isDark,
    this.maxLines = 1,
    this.keyboardType,
    this.suffixIcon,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final border = isDark ? AppColors.borderD : AppColors.borderL;
    final surface = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;

    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: GoogleFonts.dmSans(fontSize: 14, color: textPri),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.dmSans(fontSize: 13, color: textSec),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
    );
  }
}
