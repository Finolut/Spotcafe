// lib/screens/admin_edit_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cafe.dart';
import '../services/cafe_service.dart';
import '../theme/app_theme.dart';

class AdminEditScreen extends StatefulWidget {
  final Cafe? cafe;
  const AdminEditScreen({super.key, this.cafe});

  @override
  State<AdminEditScreen> createState() => _AdminEditScreenState();
}

class _AdminEditScreenState extends State<AdminEditScreen> {
  final _cafeService = CafeService();
  bool _isSaving = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _catCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _latCtrl;
  late TextEditingController _lngCtrl;
  late TextEditingController _hoursCtrl;
  late TextEditingController _photoUrlCtrl;
  late TextEditingController _ratingCtrl;
  late TextEditingController _photosCtrl;
  late TextEditingController _kecamatanCtrl;
  late TextEditingController _priceStartCtrl;
  late TextEditingController _priceEndCtrl;
  late TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    final c = widget.cafe;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _catCtrl = TextEditingController(text: c?.categoryId?.toString() ?? '');
    _addressCtrl = TextEditingController(text: c?.address ?? '');
    _descCtrl = TextEditingController(text: c?.description ?? '');
    _latCtrl = TextEditingController(text: c?.lat.toString() ?? '');
    _lngCtrl = TextEditingController(text: c?.lng.toString() ?? '');
    _hoursCtrl = TextEditingController(text: c?.openHours ?? '');
    _photoUrlCtrl = TextEditingController(text: c?.photoUrl ?? '');
    _ratingCtrl = TextEditingController(text: c?.rating.toString() ?? '4.0');
    _photosCtrl = TextEditingController(text: c != null ? jsonEncode(c.photos) : '');
    _kecamatanCtrl = TextEditingController(text: c?.kecamatan ?? '');
    _priceStartCtrl = TextEditingController(text: c?.priceStart?.toString() ?? '');
    _priceEndCtrl = TextEditingController(text: c?.priceEnd?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: c?.phone ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _catCtrl.dispose(); _addressCtrl.dispose();
    _descCtrl.dispose(); _latCtrl.dispose(); _lngCtrl.dispose();
    _hoursCtrl.dispose(); _photoUrlCtrl.dispose(); _ratingCtrl.dispose();
    _photosCtrl.dispose(); _kecamatanCtrl.dispose(); _priceStartCtrl.dispose();
    _priceEndCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      List<String> photosList = [];
      try {
        final decoded = jsonDecode(_photosCtrl.text.trim());
        if (decoded is List) {
          photosList = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {
        // Fallback jika tidak berupa JSON, pisahkan berdasarkan koma
        if (_photosCtrl.text.trim().isNotEmpty) {
          photosList = _photosCtrl.text.trim().split(',').map((e) => e.trim()).toList();
        }
      }

      final data = {
        'category_id': int.tryParse(_catCtrl.text.trim()),
        'name': _nameCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'lat': double.tryParse(_latCtrl.text.trim()) ?? (widget.cafe?.lat ?? 0.0),
        'lng': double.tryParse(_lngCtrl.text.trim()) ?? (widget.cafe?.lng ?? 0.0),
        'open_hours': _hoursCtrl.text.trim(),
        'photo_url': _photoUrlCtrl.text.trim(),
        'rating': double.tryParse(_ratingCtrl.text.trim()) ?? 4.0,
        'photos': photosList,
        'kecamatan': _kecamatanCtrl.text.trim(),
        'price_start': int.tryParse(_priceStartCtrl.text.trim()),
        'price_end': int.tryParse(_priceEndCtrl.text.trim()),
        'phone': _phoneCtrl.text.trim(),
      };

      if (widget.cafe == null) {
        // Add Mode
        await _cafeService.insertCafe(
          categoryId: data['category_id'] as int? ?? 1,
          name: data['name'] as String,
          address: data['address'] as String,
          description: data['description'] as String?,
          lat: data['lat'] as double? ?? 0.0,
          lng: data['lng'] as double? ?? 0.0,
          openHours: data['open_hours'] as String?,
          photoUrl: data['photo_url'] as String?,
          rating: data['rating'] as double? ?? 4.0,
          photos: data['photos'] as List<String>,
          kecamatan: data['kecamatan'] as String?,
          priceStart: data['price_start'] as int?,
          priceEnd: data['price_end'] as int?,
          phone: data['phone'] as String?,
        );
      } else {
        // Edit Mode
        await _cafeService.updateCafe(widget.cafe!.id, data);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berhasil menyimpan data!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true); // kembalikan true agar list direfresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildField(String label, TextEditingController ctrl, {int maxLines = 1, TextInputType type = TextInputType.text}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: type,
        style: GoogleFonts.dmSans(color: textPri),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.dmSans(color: isDark ? Colors.grey[400] : Colors.grey[600]),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: isDark ? AppColors.surfaceD : AppColors.surfaceL,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: textPri),
        title: Text(
          widget.cafe == null ? 'Tambah Cafe Baru' : 'Edit Cafe #${widget.cafe!.id}',
          style: GoogleFonts.dmSans(color: textPri, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildField('Nama Cafe', _nameCtrl),
            _buildField('Category ID (1-10)', _catCtrl, type: TextInputType.number),
            _buildField('Alamat Lengkap', _addressCtrl, maxLines: 2),
            _buildField('Deskripsi', _descCtrl, maxLines: 3),
            Row(
              children: [
                Expanded(child: _buildField('Latitude', _latCtrl, type: const TextInputType.numberWithOptions(decimal: true))),
                const SizedBox(width: 16),
                Expanded(child: _buildField('Longitude', _lngCtrl, type: const TextInputType.numberWithOptions(decimal: true))),
              ],
            ),
            _buildField('Jam Buka (contoh: Sen-Min 08:00-22:00)', _hoursCtrl),
            _buildField('URL Foto Sampul (Utama)', _photoUrlCtrl),
            _buildField('Rating (contoh: 4.5)', _ratingCtrl, type: const TextInputType.numberWithOptions(decimal: true)),
            _buildField('Kecamatan', _kecamatanCtrl),
            Row(
              children: [
                Expanded(child: _buildField('Harga Mulai', _priceStartCtrl, type: TextInputType.number)),
                const SizedBox(width: 16),
                Expanded(child: _buildField('Harga Sampai', _priceEndCtrl, type: TextInputType.number)),
              ],
            ),
            _buildField('Telepon / WA', _phoneCtrl, type: TextInputType.phone),
            _buildField('Daftar URL Foto Tambahan (Pisahkan dgn koma atau JSON Array)', _photosCtrl, maxLines: 3),
            
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Simpan Perubahan', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
