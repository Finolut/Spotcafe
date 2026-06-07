import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../models/cafe.dart';
import '../models/category.dart';
import '../services/cafe_service.dart';
import '../utils/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/cafe_card.dart';
import 'detail_screen.dart';
import 'explore_screen.dart';
import 'favorites_screen.dart';
import 'profile_screen.dart';
import 'package:flutter_tts/flutter_tts.dart';
// ─── Global Favorites State ───────────────────────────────────────
class FavoritesNotifier extends ValueNotifier<Set<int>> {
  FavoritesNotifier() : super({});
  void toggle(int id) {
    final s = Set<int>.from(value);
    s.contains(id) ? s.remove(id) : s.add(id);
    value = s;
  }
  bool isFav(int id) => value.contains(id);
}

final favoritesNotifier = FavoritesNotifier();
final navigateRequestNotifier = ValueNotifier<Cafe?>(null);
final isNavigatingGlobal = ValueNotifier<bool>(false);

// ─── Main Shell ───────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    navigateRequestNotifier.addListener(_onNavigateRequest);
  }

  void _onNavigateRequest() {
    if (navigateRequestNotifier.value != null && _tab != 0) {
      setState(() => _tab = 0);
    }
  }

  @override
  void dispose() {
    navigateRequestNotifier.removeListener(_onNavigateRequest);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg  = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final border = isDark ? AppColors.borderD  : AppColors.borderL;

    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [_MapTab(), ExploreScreen(), FavoritesScreen(), ProfileScreen()],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          border: Border(top: BorderSide(color: border, width: 0.5)),
        ),
        child: SafeArea(
          top: false,
          child: ValueListenableBuilder<bool>(
            valueListenable: isNavigatingGlobal,
            builder: (context, isNav, child) {
              if (isNav) return const SizedBox.shrink();
              return BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.map_outlined),
                activeIcon: const Icon(Icons.map_rounded),
                label: 'explore'.tr,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.local_fire_department_outlined),
                activeIcon: const Icon(Icons.local_fire_department_rounded),
                label: 'trending'.tr,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.bookmark_outline_rounded),
                activeIcon: const Icon(Icons.bookmark_rounded),
                label: 'saved'.tr,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.person_outline_rounded),
                activeIcon: const Icon(Icons.person_rounded),
                label: 'profile'.tr,
              ),
            ],
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.accent,
            unselectedItemColor: isDark ? Colors.white54 : Colors.black54,
          );
          },
          ),
        ),
      ),
    );
  }
}

// ─── Map Tab ─────────────────────────────────────────────────────
class _MapTab extends StatefulWidget {
  const _MapTab();
  @override
  State<_MapTab> createState() => _MapTabState();
}

class _MapTabState extends State<_MapTab> {
  final _service   = CafeService();
  final _search    = TextEditingController();
  final _mapCtrl   = MapController();
  final _sheetCtrl = DraggableScrollableController();

  List<Cafe>     _cafes      = [];
  List<Category> _categories = [];
  int?           _selectedCat;
  Position?      _userPos;
  bool           _loading    = true;
  String?        _error;
  Cafe?          _focused;
  double         _currentZoom = 13.0;

  String         _mapType    = 'normal';
  RouteInfo?     _routeInfo;
  bool           _isNavigating = false;
  bool           _isMinimizedNav = false;
  StreamSubscription<Position>? _positionStream;

  // Google Maps Style Navigation State
  bool           _isSelectingRoute = false;
  String         _routeMode  = 'driving'; // driving, bike, foot
  Map<String, List<RouteInfo>> _routeOptions = {};
  int            _selectedRouteIndex = 0;
  
  final FlutterTts _tts = FlutterTts();
  bool           _isMuted = false;
  int            _currentStepIndex = 0;
  bool           _hasSpokenCurrentStep = false;
  
  bool           _isMapCentered = true;

  static const _surabaya = LatLng(-7.2575, 112.7521);

  String?        _selectedRegion;

  // Kecamatan Regions Grouping
  final Map<String, List<String>> _regions = const {
    'Surabaya Pusat': [
      'Tegalsari',
      'Genteng',
      'Bubutan',
      'Simokerto',
    ],
    'Surabaya Timur': [
      'Gubeng',
      'Gunung Anyar',
      'Sukolilo',
      'Tambaksari',
      'Mulyorejo',
      'Rungkut',
      'Tenggilis Mejoyo',
    ],
    'Surabaya Barat': [
      'Benowo',
      'Pakal',
      'Asemrowo',
      'Sukomanunggal',
      'Tandes',
      'Sambikerep',
      'Lakarsantri',
    ],
    'Surabaya Selatan': [
      'Wonokromo',
      'Wonocolo',
      'Wiyung',
      'Karang Pilang',
      'Jambangan',
      'Gayungan',
      'Dukuh Pakis',
      'Sawahan',
    ],
    'Surabaya Utara': [
      'Bulak',
      'Kenjeran',
      'Semampir',
      'Pabean Cantian',
      'Krembangan',
    ],
  };

  // Center Coordinates for all 31 Kecamatan in Surabaya
  final Map<String, LatLng> _kecamatanCoords = const {
    'Tegalsari': LatLng(-7.2625, 112.7380),
    'Genteng': LatLng(-7.2580, 112.7420),
    'Bubutan': LatLng(-7.2480, 112.7300),
    'Simokerto': LatLng(-7.2430, 112.7560),
    
    'Gubeng': LatLng(-7.2800, 112.7550),
    'Gunung Anyar': LatLng(-7.3320, 112.7880),
    'Sukolilo': LatLng(-7.2950, 112.8020),
    'Tambaksari': LatLng(-7.2520, 112.7630),
    'Mulyorejo': LatLng(-7.2650, 112.7900),
    'Rungkut': LatLng(-7.3220, 112.7750),
    'Tenggilis Mejoyo': LatLng(-7.3180, 112.7580),
    
    'Benowo': LatLng(-7.2500, 112.6350),
    'Pakal': LatLng(-7.2350, 112.6150),
    'Asemrowo': LatLng(-7.2450, 112.6950),
    'Sukomanunggal': LatLng(-7.2620, 112.6920),
    'Tandes': LatLng(-7.2620, 112.6720),
    'Sambikerep': LatLng(-7.2800, 112.6500),
    'Lakarsantri': LatLng(-7.3100, 112.6450),
    
    'Wonokromo': LatLng(-7.2980, 112.7380),
    'Wonocolo': LatLng(-7.3150, 112.7350),
    'Wiyung': LatLng(-7.3000, 112.6850),
    'Karang Pilang': LatLng(-7.3250, 112.6900),
    'Jambangan': LatLng(-7.3150, 112.7150),
    'Gayungan': LatLng(-7.3280, 112.7280),
    'Dukuh Pakis': LatLng(-7.2850, 112.6900),
    'Sawahan': LatLng(-7.2700, 112.7200),
    
    'Bulak': LatLng(-7.2280, 112.7920),
    'Kenjeran': LatLng(-7.2200, 112.7750),
    'Semampir': LatLng(-7.2100, 112.7480),
    'Pabean Cantian': LatLng(-7.2200, 112.7350),
    'Krembangan': LatLng(-7.2300, 112.7250),
  };

  double _calculateDistanceSq(double lat1, double lng1, double lat2, double lng2) {
    final dLat = lat1 - lat2;
    final dLng = lng1 - lng2;
    return dLat * dLat + dLng * dLng;
  }

  String _detectKecamatan(Cafe cafe) {
    // 0. Use DB-level kecamatan if present
    if (cafe.kecamatan != null && cafe.kecamatan!.isNotEmpty) {
      for (final key in _kecamatanCoords.keys) {
        if (key.toLowerCase() == cafe.kecamatan!.toLowerCase()) {
          return key;
        }
      }
      return cafe.kecamatan!;
    }

    // 1. Direct ID/Coordinate mapping for seed data (to ensure 100% accuracy for default set)
    switch (cafe.id) {
      case 1: return 'Gubeng';
      case 2: return 'Sukolilo';
      case 3: return 'Tegalsari';
      case 4: return 'Sambikerep';
      case 5: return 'Genteng';
      case 6: return 'Mulyorejo';
      case 7: return 'Tegalsari';
      case 8: return 'Dukuh Pakis';
      case 9: return 'Tegalsari';
      case 10: return 'Tegalsari';
      case 11: return 'Mulyorejo';
      case 12: return 'Gubeng';
      case 13: return 'Tegalsari';
      case 14: return 'Dukuh Pakis';
      case 15: return 'Tambaksari';
      case 16: return 'Tegalsari';
      case 17: return 'Mulyorejo';
      case 18: return 'Wiyung';
      case 19: return 'Tegalsari';
      case 20: return 'Sambikerep';
      case 21: return 'Wiyung';
      case 22: return 'Mulyorejo';
      case 23: return 'Dukuh Pakis';
      case 24: return 'Wonokromo';
      case 25: return 'Wiyung';
    }

    // 2. Check address string for Kecamatan name (case-insensitive substring match)
    final addr = cafe.address.toLowerCase();
    
    // Custom spelling normalize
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

    // 3. Coordinate fallback (closest Kecamatan center based on Euclidean distance)
    double minDistance = double.infinity;
    String closestKec = '';
    for (final entry in _kecamatanCoords.entries) {
      final distance = _calculateDistanceSq(cafe.lat, cafe.lng, entry.value.latitude, entry.value.longitude);
      if (distance < minDistance) {
        minDistance = distance;
        closestKec = entry.key;
      }
    }
    return closestKec;
  }

  List<Cafe> get _filteredCafes {
    if (_selectedRegion == null) {
      return _cafes;
    }
    final allowedKecamatans = _regions[_selectedRegion!] ?? [];
    return _cafes.where((c) => allowedKecamatans.contains(_detectKecamatan(c))).toList();
  }

  @override
  void initState() {
    super.initState();
    _initTts();
    _init();
    navigateRequestNotifier.addListener(_onMapNavigate);
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("id-ID");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  void _onMapNavigate() {
    final c = navigateRequestNotifier.value;
    if (c != null) {
      _focusCafe(c);
      _drawRouteTo(c);
      navigateRequestNotifier.value = null;
    }
  }

  Future<void> _drawRouteTo(Cafe c) async {
    if (_userPos == null) await _loadGps();
    if (_userPos != null) {
      setState(() {
        _loading = true;
        _isSelectingRoute = true;
        _routeOptions.clear();
      });
      // Fetch concurrently
      final results = await Future.wait([
        _service.getRoute(_userPos!, c, profile: 'driving'),
        _service.getRoute(_userPos!, c, profile: 'bike'),
        _service.getRoute(_userPos!, c, profile: 'foot'),
      ]);
      if (mounted) {
        setState(() {
          if (results[0] != null && results[0].isNotEmpty) _routeOptions['driving'] = results[0];
          if (results[1] != null && results[1].isNotEmpty) _routeOptions['bike'] = results[1];
          if (results[2] != null && results[2].isNotEmpty) _routeOptions['foot'] = results[2];
          
          _selectedRouteIndex = 0;
          final routes = _routeOptions[_routeMode];
          if (routes != null && routes.isNotEmpty) {
            _routeInfo = routes[_selectedRouteIndex];
          } else {
            _routeInfo = null;
          }
          _loading = false;
        });
        if (_routeInfo != null) {
          final bounds = LatLngBounds.fromPoints(_routeInfo!.points);
          _mapCtrl.fitCamera(CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.only(left: 40, right: 40, top: 120, bottom: 400),
          ));
        }
      }
    }
  }

  void _changeRouteMode(String mode) {
    if (_routeOptions[mode] != null && _routeOptions[mode]!.isNotEmpty) {
      setState(() {
        _routeMode = mode;
        _selectedRouteIndex = 0;
        _routeInfo = _routeOptions[mode]![0];
      });
      if (_routeInfo != null) {
        final bounds = LatLngBounds.fromPoints(_routeInfo!.points);
        _mapCtrl.fitCamera(CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.only(left: 40, right: 40, top: 120, bottom: 400),
        ));
      }
    }
  }

  void _changeAlternativeRoute() {
    final routes = _routeOptions[_routeMode];
    if (routes != null && routes.length > 1) {
      setState(() {
        _selectedRouteIndex = (_selectedRouteIndex + 1) % routes.length;
        _routeInfo = routes[_selectedRouteIndex];
      });
      if (_routeInfo != null) {
        final bounds = LatLngBounds.fromPoints(_routeInfo!.points);
        _mapCtrl.fitCamera(CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.only(left: 40, right: 40, top: 120, bottom: 400),
        ));
      }
    }
  }

  void _recenterMap() {
    if (_userPos != null) {
      setState(() {
        _isMapCentered = true;
      });
      _mapCtrl.move(LatLng(_userPos!.latitude, _userPos!.longitude), 18);
      if (_userPos!.heading > 0) {
        _mapCtrl.rotate(_userPos!.heading);
      }
    }
  }

  String _formatDuration(double minutes) {
    int m = minutes.round();
    if (m < 60) return '$m mnt';
    int h = m ~/ 60;
    int rem = m % 60;
    if (rem == 0) return '$h jam';
    return '$h jam $rem mnt';
  }

  void _startNavigation() {
    if (_userPos == null || _focused == null || _routeInfo == null) return;
    setState(() {
      _isNavigating = true;
      _isSelectingRoute = false;
      _isMapCentered = true;
    });
    isNavigatingGlobal.value = true;
    _currentStepIndex = 0;
    _hasSpokenCurrentStep = false;
    
    // Subscribe to location updates
    _positionStream = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        forceLocationManager: true,
        intervalDuration: Duration(seconds: 1),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationText: "Navigasi SpotCafe sedang berjalan",
          notificationTitle: "Navigasi Aktif",
          enableWakeLock: true,
        ),
      ),
    ).listen((Position position) {
      if (mounted) {
        setState(() {
          _userPos = position;
        });
        // Auto center map on user when navigating
        if (_isMapCentered) {
          _mapCtrl.move(LatLng(position.latitude, position.longitude), 18);
          if (position.heading > 0) {
            _mapCtrl.rotate(position.heading);
          }
        }
        
        // TTS Logic
        if (_routeInfo != null && _routeInfo!.steps.isNotEmpty && _currentStepIndex < _routeInfo!.steps.length) {
          final currentStep = _routeInfo!.steps[_currentStepIndex];
          final distToNext = Geolocator.distanceBetween(
            position.latitude, position.longitude,
            currentStep.location.latitude, currentStep.location.longitude,
          );
          
          if (distToNext < 100 && !_hasSpokenCurrentStep && !_isMuted) {
            _tts.speak(currentStep.instruction);
            _hasSpokenCurrentStep = true;
          }
          if (distToNext < 20) {
            _currentStepIndex++;
            _hasSpokenCurrentStep = false;
          }
        }
      }
    });
    
    // Move to current pos immediately
    _mapCtrl.move(LatLng(_userPos!.latitude, _userPos!.longitude), 18);
    if (_userPos!.heading > 0) {
      _mapCtrl.rotate(_userPos!.heading);
    }

    
    // Hide bottom sheet slightly
    if (_sheetCtrl.isAttached) {
      _sheetCtrl.animateTo(0.1, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  void _stopNavigation() {
    setState(() {
      _isNavigating = false;
      _isMinimizedNav = false;
      _isSelectingRoute = false;
      _routeInfo = null; // Clean up route
      _routeOptions = {}; // Clean up options
    });
    isNavigatingGlobal.value = false;
    _tts.stop();
    _mapCtrl.rotate(0); // Reset map rotation
    _positionStream?.cancel();
    _positionStream = null;
    if (_focused != null) {
      _focusCafe(_focused!);
    }
  }

  void _showMapTypeDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.5), borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 12),
              Text('Pilih Model Peta', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.map_rounded),
                title: const Text('Normal'),
                trailing: _mapType == 'normal' ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () { setState(() => _mapType = 'normal'); Navigator.pop(context); },
              ),
              ListTile(
                leading: const Icon(Icons.satellite_alt_rounded),
                title: const Text('Satelit'),
                trailing: _mapType == 'satellite' ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () { setState(() => _mapType = 'satellite'); Navigator.pop(context); },
              ),
              ListTile(
                leading: const Icon(Icons.terrain_rounded),
                title: const Text('Topografi'),
                trailing: _mapType == 'terrain' ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () { setState(() => _mapType = 'terrain'); Navigator.pop(context); },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showKecamatanSelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final textPri = isDark ? AppColors.textPrimD : AppColors.textPrimL;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;
    final border = isDark ? AppColors.borderD : AppColors.borderL;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            'Pilih Wilayah',
                            style: GoogleFonts.dmSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: textPri,
                            ),
                          ),
                          const Spacer(),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedRegion = null;
                                  });
                                  setSheetState(() {});
                                  Navigator.pop(context);
                                },
                                child: Text(
                                  'Reset',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: border, height: 1),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        children: _regions.keys.map((regionName) {
                          final isSelected = _selectedRegion == regionName;
                          
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedRegion = isSelected ? null : regionName;
                                if (_focused != null && _selectedRegion != null) {
                                  final allowedKecamatans = _regions[_selectedRegion!] ?? [];
                                  if (!allowedKecamatans.contains(_detectKecamatan(_focused!))) {
                                    _focused = null;
                                    if (!_isNavigating) {
                                      _routeInfo = null;
                                    }
                                  }
                                }
                              });
                              setSheetState(() {});
                              Navigator.pop(context);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.accent : (isDark ? AppColors.surfaceVarD : Colors.grey.shade50),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: isSelected ? AppColors.accent : border),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.map_outlined, color: isSelected ? Colors.white : AppColors.accent),
                                  const SizedBox(width: 16),
                                  Text(
                                    regionName,
                                    style: GoogleFonts.dmSans(
                                      fontSize: 16,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                      color: isSelected ? Colors.white : textPri,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (isSelected)
                                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _init() async {
    await Future.wait([_loadCafes(), _loadCategories(), _loadGps()]);
  }

  Future<void> _loadCafes({int? catId}) async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _service.getCafes(categoryId: catId);
      if (mounted) setState(() { _cafes = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Gagal memuat data.'; _loading = false; });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await _service.getCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  Future<void> _loadGps() async {
    final pos = await _service.getUserLocation();
    if (mounted) setState(() => _userPos = pos);
    if (pos != null) {
      _mapCtrl.move(LatLng(pos.latitude, pos.longitude), 14);
    }
  }

  Future<void> _doSearch(String q) async {
    if (q.isEmpty) { _loadCafes(catId: _selectedCat); return; }
    setState(() => _loading = true);
    try {
      final r = await _service.searchCafes(q);
      if (mounted) setState(() { _cafes = r; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _focusCafe(Cafe c) {
    setState(() {
      _focused = c;
      _isSelectingRoute = false;
      if (!_isNavigating) {
        _routeInfo = null;
        _routeOptions = {};
      }
      _mapCtrl.rotate(0);
    });
    _mapCtrl.move(LatLng(c.lat, c.lng), 16);
    if (_sheetCtrl.isAttached) {
      _sheetCtrl.animateTo(0.38, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  void _toUser() {
    if (_userPos != null) {
      _mapCtrl.move(LatLng(_userPos!.latitude, _userPos!.longitude), 15);
    }
  }

  List<Marker> _markers() {
    final list = <Marker>[];
    if (_userPos != null) {
      list.add(Marker(
        point: LatLng(_userPos!.latitude, _userPos!.longitude),
        width: 20, height: 20,
        child: RepaintBoundary(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 8)],
            ),
          ),
        ),
      ));
    }

    // Dynamic marker size based on zoom level
    double baseSize = 40.0;
    if (_currentZoom < 14) {
      baseSize = 40.0 * (_currentZoom / 14.0);
      if (baseSize < 14.0) baseSize = 14.0; // Minimal size to keep it visible
    }

    for (final c in _filteredCafes) {
      final isFoc = _focused?.id == c.id;
      if ((_isSelectingRoute || _isNavigating) && !isFoc) continue;
      
      list.add(Marker(
        point: LatLng(c.lat, c.lng),
        width: isFoc ? 52 : baseSize,
        height: isFoc ? 52 : baseSize,
        child: RepaintBoundary(
          child: GestureDetector(
            onTap: () => _focusCafe(c),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isFoc ? AppColors.accent : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isFoc ? AppColors.accent : AppColors.borderL,
                  width: isFoc ? 2.5 : (baseSize > 24 ? 2.0 : 1.0),
                ),
                boxShadow: baseSize > 20 ? [
                  BoxShadow(
                    color: (isFoc ? AppColors.accent : Colors.black).withOpacity(0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ] : null,
              ),
              child: Icon(
                Icons.local_cafe_rounded,
                size: isFoc ? 26 : (baseSize > 24 ? 20 : (baseSize > 18 ? 12 : 8)),
                color: isFoc ? Colors.white : AppColors.accent,
              ),
            ),
          ),
        ),
      ));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark  = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceD : AppColors.surfaceL;
    final border  = isDark ? AppColors.borderD  : AppColors.borderL;
    final textSec = isDark ? AppColors.textSecD : AppColors.textSecL;

    return PopScope(
      canPop: !(_isNavigating && !_isMinimizedNav),
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_isNavigating && !_isMinimizedNav) {
          setState(() {
            _isMinimizedNav = true;
            _focused = null;
            _isSelectingRoute = false;
          });
          isNavigatingGlobal.value = false; // Restore global bottom nav bar
        }
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _userPos != null
                  ? LatLng(_userPos!.latitude, _userPos!.longitude)
                  : _surabaya,
              initialZoom: 13,
              onPositionChanged: (camera, hasGesture) {
                final z = camera.zoom;
                final double oldZoom = _currentZoom;
                final double newZoom = z ?? _currentZoom;
                
                bool shouldUpdate = false;
                if ((oldZoom >= 14.0 && newZoom < 14.0) || (oldZoom < 14.0 && newZoom >= 14.0)) {
                  shouldUpdate = true;
                } else if (newZoom < 14.0) {
                  // Throttle updates inside variable marker size zone to avoid continuous rebuilds
                  if ((newZoom - oldZoom).abs() >= 0.15) {
                    shouldUpdate = true;
                  }
                }
                
                if (shouldUpdate) {
                  setState(() {
                    _currentZoom = newZoom;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _mapType == 'satellite'
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : _mapType == 'terrain'
                        ? 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png'
                        : isDark
                            ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: _mapType == 'terrain'
                    ? const ['a', 'b', 'c']
                    : (isDark && _mapType == 'normal' ? const ['a', 'b', 'c', 'd'] : const []),
                userAgentPackageName: 'com.spotcafe.app',
              ),
              if (_routeInfo != null && _routeInfo!.points.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routeInfo!.points,
                      strokeWidth: 5.0,
                      color: AppColors.accent,
                    ),
                  ],
                ),
              MarkerLayer(markers: _markers()),
              const RichAttributionWidget(
                attributions: [TextSourceAttribution('OpenStreetMap contributors')],
              ),
            ],
          ),

          // ── Floating top bar ─────────────────────────────────
          if (!_isSelectingRoute && (!_isNavigating || _isMinimizedNav))
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Glass search bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          decoration: BoxDecoration(
                            color: surface.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border.withOpacity(0.8)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20),
                            ],
                          ),
                          child: TextField(
                            controller: _search,
                            onChanged: _doSearch,
                            style: GoogleFonts.dmSans(fontSize: 14, color: isDark ? AppColors.textPrimD : AppColors.textPrimL),
                            decoration: InputDecoration(
                              hintText: 'Cari nama atau alamat cafe...',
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
                      ),
                    ),

                    // Category filter chips
                    if (_categories.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 36,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length + 1,
                          itemBuilder: (_, i) {
                            if (i == 0) {
                              final sel = _selectedCat == null;
                              return _FilterChip(
                                label: 'Semua',
                                selected: sel,
                                onTap: () {
                                  setState(() {
                                    _selectedCat = null;
                                    _search.clear();
                                    _focused = null;
                                    if (!_isNavigating) {
                                      _routeInfo = null;
                                    }
                                  });
                                  _loadCafes();
                                },
                                isDark: isDark,
                              );
                            }
                            final cat = _categories[i - 1];
                            final sel = _selectedCat == cat.id;
                            return _FilterChip(
                              icon: cat.icon,
                              label: cat.name,
                              selected: sel,
                              onTap: () {
                                setState(() {
                                  _selectedCat = cat.id;
                                  _focused = null;
                                  if (!_isNavigating) {
                                    _routeInfo = null;
                                  }
                                });
                                _loadCafes(catId: cat.id);
                              },
                              isDark: isDark,
                            );
                          },
                        ),
                      ),
                    ],

                    // Kecamatan Filter Row
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _FilterChip(
                            icon: '📍',
                            label: _selectedRegion == null ? 'Semua Wilayah' : _selectedRegion!,
                            selected: _selectedRegion != null,
                            onTap: _showKecamatanSelector,
                            isDark: isDark,
                          ),
                          if (_selectedRegion != null)
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedRegion = null;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: (isDark ? AppColors.surfaceD : AppColors.surfaceL).withOpacity(0.92),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark ? AppColors.borderD : AppColors.borderL,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.close_rounded, size: 14, color: isDark ? Colors.white70 : AppColors.textPrimL),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Hapus Filter',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 12,
                                        color: isDark ? Colors.white70 : AppColors.textPrimL,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Floating location button ──────────────────────────
          Positioned(
            right: 16,
            bottom: 300,
            child: _FloatButton(
              icon: Icons.my_location_rounded,
              onTap: _toUser,
            ),
          ),

          // ── Map Type button ──────────────────────────────
          Positioned(
            right: 16,
            bottom: 360,
            child: _FloatButton(
              icon: Icons.layers_outlined,
              onTap: _showMapTypeDialog,
            ),
          ),

          // ── Navigation Top Banner & Overlays ──────────────────
          if (_isNavigating && !_isMinimizedNav && _routeInfo != null && _routeInfo!.steps.isNotEmpty && _currentStepIndex < _routeInfo!.steps.length)
            Positioned(
              top: 50,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade800,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 8))],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.turn_right_rounded, color: Colors.white, size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _routeInfo!.steps[_currentStepIndex].instruction,
                            style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_userPos != null ? Geolocator.distanceBetween(_userPos!.latitude, _userPos!.longitude, _routeInfo!.steps[_currentStepIndex].location.latitude, _routeInfo!.steps[_currentStepIndex].location.longitude).round() : _routeInfo!.steps[_currentStepIndex].distance.round()} meter lagi', 
                            style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.8))
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(_isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white),
                      onPressed: () {
                        setState(() {
                          _isMuted = !_isMuted;
                          if (_isMuted) _tts.stop();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            
          // ── Navigation Compass & Recenter ───────────────────
          if (_isNavigating && !_isMinimizedNav)
            Positioned(
              right: 16,
              bottom: 200,
              child: Column(
                children: [
                  FloatingActionButton.small(
                    heroTag: 'compassBtn',
                    backgroundColor: surface,
                    foregroundColor: textSec,
                    onPressed: () => _mapCtrl.rotate(0),
                    child: Transform.rotate(
                      angle: _mapCtrl.camera.rotationRad,
                      child: const Icon(Icons.explore_rounded),
                    ),
                  ),
                  if (!_isMapCentered) ...[
                    const SizedBox(height: 8),
                    FloatingActionButton.extended(
                      heroTag: 'recenterBtn',
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      onPressed: _recenterMap,
                      icon: const Icon(Icons.my_location_rounded),
                      label: const Text('Tengahin'),
                    ),
                  ],
                ],
              ),
            ),

          // ── Stop Navigation button ──────────────────────
          if (_isNavigating && !_isMinimizedNav)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceD : AppColors.surfaceL,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: _stopNavigation,
                      borderRadius: BorderRadius.circular(50),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close_rounded, color: isDark ? Colors.white : Colors.black, size: 24),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatDuration(_routeInfo?.durationMinutes ?? 0),
                            style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w700, color: isDark ? Colors.green.shade400 : Colors.green.shade700),
                          ),
                          Text(
                            '${_routeInfo?.distanceKm.toStringAsFixed(1) ?? "0"} km',
                            style: GoogleFonts.dmSans(fontSize: 14, color: textSec, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    if ((_routeOptions[_routeMode]?.length ?? 0) > 1)
                      IconButton(
                        icon: const Icon(Icons.alt_route_rounded, color: AppColors.accent, size: 28),
                        onPressed: _changeAlternativeRoute,
                        tooltip: 'Rute Alternatif',
                      ),
                  ],
                ),
              ),
            ),

          // ── Mini Widget Navigasi ─────────────────────────
          if (_isNavigating && _isMinimizedNav && _routeInfo != null && _routeInfo!.steps.isNotEmpty && _currentStepIndex < _routeInfo!.steps.length)
            Positioned(
              right: 16,
              bottom: 85, // above global bottom nav bar
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _isMinimizedNav = false;
                  });
                  isNavigatingGlobal.value = true;
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade800,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.turn_right_rounded, color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 180,
                            child: Text(
                              _routeInfo!.steps[_currentStepIndex].instruction,
                              style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.white),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${_userPos != null ? Geolocator.distanceBetween(_userPos!.latitude, _userPos!.longitude, _routeInfo!.steps[_currentStepIndex].location.latitude, _routeInfo!.steps[_currentStepIndex].location.longitude).round() : _routeInfo!.steps[_currentStepIndex].distance.round()} m', 
                            style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.8))
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── Draggable Bottom Sheet ────────────────────────────
          if ((_selectedCat != null || _search.text.isNotEmpty || _focused != null) && (!_isNavigating || _isMinimizedNav))
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (notif) {
                if (notif.extent <= 0.15 && !_isSelectingRoute) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _focused = null;
                        _isSelectingRoute = false;
                        if (!_isNavigating) {
                          _routeInfo = null;
                        }
                        _selectedCat = null;
                        _selectedRegion = null;
                        _search.clear();
                        _doSearch('');
                      });
                    }
                  });
                }
                return false;
              },
              child: DraggableScrollableSheet(
                controller: _sheetCtrl,
                initialChildSize: _focused != null ? 0.42 : 0.28,
                minChildSize: 0.1,
                maxChildSize: _focused != null ? 0.42 : 0.85,
                snap: true,
                snapSizes: _focused != null ? const [0.1, 0.28, 0.42] : const [0.1, 0.28, 0.38, 0.55, 0.85],
              builder: (ctx, scrollCtrl) {
                return Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.4 : 0.1),
                        blurRadius: 24,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: CustomScrollView(
                    controller: scrollCtrl,
                    slivers: [
                      // Handle
                      SliverToBoxAdapter(
                        child: Center(
                          child: Container(
                            margin: const EdgeInsets.only(top: 12, bottom: 8),
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                      
                      if (_isSelectingRoute && _focused != null) ...[
                        // ── Route Selection View ──
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.arrow_back_rounded),
                                      onPressed: () => setState(() => _isSelectingRoute = false),
                                    ),
                                    Expanded(
                                      child: Text(
                                        'Rute ke ${_focused!.name}',
                                        style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700),
                                        maxLines: 1, overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.share_rounded, size: 20),
                                      onPressed: () {},
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 20),
                                      onPressed: () {
                                        setState(() {
                                          _focused = null;
                                          _isSelectingRoute = false;
                                          if (!_isNavigating) {
                                            _routeInfo = null;
                                          }
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                if (_loading)
                                  const Center(child: CircularProgressIndicator())
                                else
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _RouteModeBtn(
                                        icon: Icons.directions_car_rounded,
                                        label: (_routeOptions['driving']?.isNotEmpty ?? false) ? _formatDuration(_routeOptions['driving']!.first.durationMinutes) : '-',
                                        isSelected: _routeMode == 'driving',
                                        onTap: () => _changeRouteMode('driving'),
                                      ),
                                      _RouteModeBtn(
                                        icon: Icons.two_wheeler_rounded,
                                        label: (_routeOptions['bike']?.isNotEmpty ?? false) ? _formatDuration(_routeOptions['bike']!.first.durationMinutes) : '-',
                                        isSelected: _routeMode == 'bike',
                                        onTap: () => _changeRouteMode('bike'),
                                      ),
                                      _RouteModeBtn(
                                        icon: Icons.directions_walk_rounded,
                                        label: (_routeOptions['foot']?.isNotEmpty ?? false) ? _formatDuration(_routeOptions['foot']!.first.durationMinutes) : '-',
                                        isSelected: _routeMode == 'foot',
                                        onTap: () => _changeRouteMode('foot'),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 24),
                                if (_routeInfo != null)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_formatDuration(_routeInfo!.durationMinutes)} (${_routeInfo!.distanceKm.toStringAsFixed(1)} km)',
                                        style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w700, color: isDark ? AppColors.accent : Colors.teal.shade700),
                                      ),
                                      Text('Rute tercepat', style: GoogleFonts.dmSans(color: textSec)),
                                      const SizedBox(height: 16),
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: _startNavigation,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.accent,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                          ),
                                          icon: const Icon(Icons.navigation_rounded),
                                          label: Text('Mulai', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700)),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (_focused != null) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _focused!.photoUrl != null && _focused!.photoUrl!.isNotEmpty
                                      ? Image.network(
                                          _focused!.photoUrl!,
                                          width: 90,
                                          height: 120,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            width: 90,
                                            height: 120,
                                            color: isDark ? AppColors.surfaceVarD : Colors.grey.shade300,
                                            child: const Icon(Icons.local_cafe_rounded, color: Colors.grey),
                                          ),
                                        )
                                      : Container(
                                          width: 90,
                                          height: 120,
                                          color: isDark ? AppColors.surfaceVarD : Colors.grey.shade300,
                                          child: const Icon(Icons.local_cafe_rounded, color: Colors.grey),
                                        ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _focused!.name,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? AppColors.textPrimD : AppColors.textPrimL,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(_focused!.rating.toStringAsFixed(1), style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: isDark ? AppColors.textPrimD : AppColors.textPrimL)),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.star_rounded, color: AppColors.star, size: 16),
                                          const SizedBox(width: 8),
                                          Text('•', style: TextStyle(color: textSec)),
                                          const SizedBox(width: 8),
                                          Text('Restoran', style: GoogleFonts.dmSans(color: textSec, fontSize: 13)),
                                          if (_userPos != null) ...[
                                            const SizedBox(width: 8),
                                            Text('•', style: TextStyle(color: textSec)),
                                            const SizedBox(width: 8),
                                            const Icon(Icons.near_me_rounded, color: AppColors.accent, size: 13),
                                            const SizedBox(width: 4),
                                            Text(
                                              _service.formatDistance(_userPos!, _focused!),
                                              style: GoogleFonts.dmSans(
                                                color: AppColors.accent,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(_focused!.address, style: GoogleFonts.dmSans(color: textSec, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          // Favorite button
                                          ValueListenableBuilder<Set<int>>(
                                            valueListenable: favoritesNotifier,
                                            builder: (context, favs, _) {
                                              final isFav = favs.contains(_focused!.id);
                                              return InkWell(
                                                onTap: () => favoritesNotifier.toggle(_focused!.id),
                                                borderRadius: BorderRadius.circular(50),
                                                child: Container(
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: isDark ? AppColors.surfaceVarD : Colors.grey.shade100,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    isFav ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                                                    color: isFav ? AppColors.accent : textSec,
                                                    size: 20,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(width: 8),
                                          // Share button
                                          InkWell(
                                            onTap: () {},
                                            borderRadius: BorderRadius.circular(50),
                                            child: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: isDark ? AppColors.surfaceVarD : Colors.grey.shade100,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(Icons.share_rounded, color: textSec, size: 20),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          // Close button
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                _focused = null;
                                                _isSelectingRoute = false;
                                                if (!_isNavigating) {
                                                  _routeInfo = null;
                                                }
                                              });
                                            },
                                            borderRadius: BorderRadius.circular(50),
                                            child: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: isDark ? AppColors.surfaceVarD : Colors.grey.shade100,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Icon(Icons.close_rounded, color: textSec, size: 20),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            child: Row(
                              children: [
                                  Expanded(
                                    child: _ActionBtn(
                                      icon: Icons.directions_rounded,
                                      label: 'Rute',
                                      isPrimary: true,
                                      onTap: () => _drawRouteTo(_focused!),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _ActionBtn(
                                      icon: Icons.restaurant_menu_rounded,
                                      label: 'Detail',
                                      isPrimary: false,
                                      isDark: isDark,
                                      onTap: () {
                                        Navigator.push(context, _slide(DetailScreen(cafe: _focused!, userPosition: _userPos)));
                                      },
                                    ),
                                  ),
                                ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: const SizedBox(height: 24)),
                      ] else ...[
                        // Header row
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                            child: Row(
                              children: [
                                Text(
                                  'Cafe Terdekat',
                                  style: GoogleFonts.dmSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppColors.textPrimD : AppColors.textPrimL,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${_filteredCafes.length} tempat',
                                  style: GoogleFonts.dmSans(fontSize: 13, color: textSec),
                                ),
                              ],
                            ),
                          ),
                        ),

                    // Cafe list
                    if (_loading)
                      const SliverToBoxAdapter(child: Center(child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(color: AppColors.accent),
                      )))
                    else if (_error != null)
                      SliverToBoxAdapter(child: Center(child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(_error!, style: const TextStyle(color: Colors.red)),
                      )))
                    else if (_filteredCafes.isEmpty)
                      SliverToBoxAdapter(child: Center(child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text('Tidak ada cafe ditemukan.',
                            style: GoogleFonts.dmSans(color: textSec)),
                      )))
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        sliver: SliverList.builder(
                          itemCount: _filteredCafes.length,
                          itemBuilder: (_, i) {
                            final c = _filteredCafes[i];
                            final dist = _userPos != null
                                ? _service.formatDistance(_userPos!, c)
                                : null;
                            return ValueListenableBuilder<Set<int>>(
                              valueListenable: favoritesNotifier,
                              builder: (_, favs, __) => CafeListTile(
                                cafe: c,
                                distanceLabel: dist,
                                isFavorite: favs.contains(c.id),
                                onFavoriteToggle: () => favoritesNotifier.toggle(c.id),
                                onTap: () {
                                  _focusCafe(c);
                                  Navigator.push(context, _slide(
                                    DetailScreen(cafe: c, userPosition: _userPos),
                                  ));
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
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

  @override
  void dispose() {
    _positionStream?.cancel();
    navigateRequestNotifier.removeListener(_onMapNavigate);
    _search.dispose();
    _sheetCtrl.dispose();
    super.dispose();
  }
}

// ─── Filter chip widget ───────────────────────────────────────────
class _FilterChip extends StatelessWidget {
  final String? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _FilterChip({
    this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.accent
              : (isDark ? AppColors.surfaceD : AppColors.surfaceL).withOpacity(0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.accent : (isDark ? AppColors.borderD : AppColors.borderL),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Text(icon!, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected
                    ? Colors.white
                    : (isDark ? AppColors.textPrimD : AppColors.textPrimL),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Floating action button ───────────────────────────────────────
class _FloatButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _FloatButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceD : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: isDark ? AppColors.borderD : AppColors.borderL),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, size: 22, color: AppColors.accent),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final bool isDark;
  final VoidCallback onTap;
  final Color? colorOverride;
  final Color? textColorOverride;

  const _ActionBtn({
    required this.icon, required this.label,
    required this.isPrimary, this.isDark = false, required this.onTap,
    this.colorOverride, this.textColorOverride,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: colorOverride ?? (isPrimary ? AppColors.accent : Colors.transparent),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorOverride ?? (isPrimary ? AppColors.accent : (isDark ? AppColors.borderD : AppColors.borderL)),
            width: isPrimary || colorOverride != null ? 0 : 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: textColorOverride ?? (isPrimary ? Colors.white : AppColors.accent)),
            const SizedBox(width: 8),
            Text(label,
                style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColorOverride ?? (isPrimary ? Colors.white : AppColors.accent))),
          ],
        ),
      ),
    );
  }
}



// --- Route Mode Button --------------------------------------------
class _RouteModeBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RouteModeBtn({super.key, required this.icon, required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.accent : Colors.grey;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.dmSans(color: color, fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
          const SizedBox(height: 4),
          if (isSelected)
            Container(width: 40, height: 3, decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(2))),
        ],
      ),
    );
  }
}
