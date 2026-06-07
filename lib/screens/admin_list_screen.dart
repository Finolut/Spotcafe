// lib/screens/admin_list_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cafe.dart';
import '../services/cafe_service.dart';
import '../theme/app_theme.dart';
import 'admin_edit_screen.dart';

class AdminListScreen extends StatefulWidget {
  const AdminListScreen({super.key});

  @override
  State<AdminListScreen> createState() => _AdminListScreenState();
}

class _AdminListScreenState extends State<AdminListScreen> {
  final _cafeService = CafeService();
  bool _isLoading = true;
  List<Cafe> _cafes = [];
  List<Cafe> _filteredCafes = [];
  String? _selectedRegion;

  static const _regions = [
    'Surabaya Pusat',
    'Surabaya Utara',
    'Surabaya Timur',
    'Surabaya Selatan',
    'Surabaya Barat',
  ];

  static const Map<String, List<String>> _regionKecamatanMap = {
    'Surabaya Pusat': ['tegalsari', 'simokerto', 'genteng', 'bubutan'],
    'Surabaya Utara': ['bulak', 'kenjeran', 'semampir', 'pabean cantian', 'krembangan'],
    'Surabaya Timur': ['gubeng', 'gunung anyar', 'sukolilo', 'tambaksari', 'mulyorejo', 'rungkut', 'tenggilis mejoyo'],
    'Surabaya Selatan': ['wonokromo', 'wonocolo', 'wiyung', 'karang pilang', 'jambangan', 'gayungan', 'dukuh pakis', 'sawahan'],
    'Surabaya Barat': ['benowo', 'pakal', 'asemrowo', 'sukomanunggal', 'tandes', 'sambikerep', 'lakarsantri'],
  };

  @override
  void initState() {
    super.initState();
    _loadCafes();
  }

  Future<void> _loadCafes() async {
    setState(() => _isLoading = true);
    try {
      final cafes = await _cafeService.getCafes();
      setState(() {
        _cafes = cafes;
        _filterCafes();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterCafes() {
    if (_selectedRegion == null) {
      _filteredCafes = List.from(_cafes);
    } else {
      final validKecamatans = _regionKecamatanMap[_selectedRegion] ?? [];
      _filteredCafes = _cafes.where((c) {
        if (c.kecamatan == null) return false;
        final kec = c.kecamatan!.toLowerCase();
        return validKecamatans.any((valid) => kec.contains(valid));
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final surface = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Kelola Data Cafe',
          style: GoogleFonts.dmSans(color: textPri, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        iconTheme: IconThemeData(color: textPri),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCafes,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Category
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: surface,
            child: DropdownButtonFormField<String?>(
              value: _selectedRegion,
              decoration: InputDecoration(
                labelText: 'Filter Wilayah',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: bg,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua Wilayah')),
                ..._regions.map((r) => DropdownMenuItem(
                  value: r,
                  child: Text(r, style: GoogleFonts.dmSans()),
                )),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedRegion = val;
                  _filterCafes();
                });
              },
            ),
          ),
          
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredCafes.length,
                    itemBuilder: (context, index) {
                      final cafe = _filteredCafes[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        color: surface,
                        elevation: 0,
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          title: Text(
                            cafe.name,
                            style: GoogleFonts.dmSans(fontWeight: FontWeight.bold, color: textPri),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(cafe.address, style: GoogleFonts.dmSans(color: textSec, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 8),
                              Text('ID: ${cafe.id} | Rating: ${cafe.rating}', style: GoogleFonts.dmSans(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                            ],
                          ),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              final updated = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AdminEditScreen(cafe: cafe)),
                              );
                              if (updated == true) {
                                _loadCafes();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Edit'),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.accent,
        onPressed: () async {
          final added = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminEditScreen()),
          );
          if (added == true) {
            _loadCafes();
          }
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
