// lib/screens/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart'; // Akses ke themeNotifier
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'auth_screen.dart';
import 'admin_list_screen.dart';
import 'admin_scan_screen.dart';
import '../utils/app_localizations.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthService();
  bool _notificationsOn = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF141414) : const Color(0xFFF7F7F7),
      body: StreamBuilder(
        stream: _auth.authStateChanges,
        builder: (context, snapshot) {
          final user = _auth.currentUser;

          if (user == null) {
            return _buildGuestView(isDark);
          }

          return _buildProfileView(user, isDark);
        },
      ),
    );
  }

  Widget _buildGuestView(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_circle_outlined, size: 80, color: AppColors.accent.withValues(alpha: 0.5)),
            const SizedBox(height: 24),
            Text(
              'Anda Belum Login',
              style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Silakan masuk atau daftar untuk mulai mereview cafe dan menyimpan profil Anda.',
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(color: isDark ? Colors.white70 : Colors.black54),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Masuk / Daftar', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileView(user, bool isDark) {
    final name = user.userMetadata?['full_name'] ?? 'Pengguna Tanpa Nama';
    final email = user.email ?? '-';

    return FutureBuilder<String>(
      future: _auth.getUserRole(),
      builder: (context, roleSnapshot) {
        final role = roleSnapshot.data ?? 'user';
        return Stack(
          children: [
            // Latar belakang lengkung (Curved Header)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 320,
              child: ClipPath(
                clipper: _HeaderClipper(),
                child: Container(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                ),
              ),
            ),
            
            // Konten Profil
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                children: [
                  // Ikon-ikon bagian atas (Top Bar)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.notifications_none_rounded, color: isDark ? Colors.white : Colors.black87),
                        onPressed: () {},
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.history_rounded, color: isDark ? Colors.white : Colors.black87),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: Icon(Icons.more_vert_rounded, color: isDark ? Colors.white : Colors.black87),
                            onPressed: () {},
                          ),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  // Foto Profil & Ikon Edit
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundColor: AppColors.accent,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'U',
                            style: GoogleFonts.dmSans(fontSize: 48, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                )
                              ]
                            ),
                            child: Icon(Icons.edit_rounded, size: 18, color: isDark ? Colors.white : Colors.black87),
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Nama dan Info User
                  Center(
                    child: Text(name, style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(email, style: GoogleFonts.dmSans(fontSize: 14, color: isDark ? Colors.white70 : Colors.black54)),
                  ),
                  
                  // Badge Admin jika user adalah admin
                  if (role == 'admin') ...[
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text('ADMINISTRATOR', style: GoogleFonts.dmSans(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 40),
                  
                  // Bagian 1: Akun
                  _buildCardGroup(isDark, [
                    _buildSettingsItem(
                      icon: Icons.badge_outlined,
                      title: 'Edit profile information',
                      isDark: isDark,
                      onTap: () {},
                    ),
                    _buildSettingsItem(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notifications',
                      isDark: isDark,
                      trailingText: _notificationsOn ? 'ON' : 'OFF',
                      onTap: () {
                        setState(() {
                          _notificationsOn = !_notificationsOn;
                        });
                      },
                    ),
                    _buildSettingsItem(
                      icon: Icons.translate_rounded,
                      title: 'Language',
                      isDark: isDark,
                      trailingText: 'English',
                      onTap: () {},
                    ),
                  ]),
                  
                  const SizedBox(height: 16),
                  
                  // Bagian 2: Keamanan & Tema
                  _buildCardGroup(isDark, [
                    _buildSettingsItem(
                      icon: Icons.verified_user_outlined,
                      title: 'Security',
                      isDark: isDark,
                      onTap: () {},
                    ),
                    _buildSettingsItem(
                      icon: Icons.dark_mode_outlined,
                      title: 'dark_mode'.tr,
                      isDark: isDark,
                      trailingText: isDark ? 'Dark mode' : 'Light mode',
                      onTap: () {
                        // Ubah tema aplikasi secara real-time
                        if (isDark) {
                          themeNotifier.value = ThemeMode.light;
                        } else {
                          themeNotifier.value = ThemeMode.dark;
                        }
                      },
                    ),
                    _buildSettingsItem(
                      icon: Icons.language_rounded,
                      title: 'language'.tr,
                      trailing: ValueListenableBuilder<Locale>(
                        valueListenable: localeNotifier,
                        builder: (context, locale, _) {
                          final isEn = locale.languageCode == 'en';
                          return Switch(
                            value: isEn,
                            activeColor: AppColors.accent,
                            onChanged: (val) {
                              if (val) {
                                localeNotifier.value = const Locale('en');
                              } else {
                                localeNotifier.value = const Locale('id');
                              }
                            },
                          );
                        },
                      ),
                      isDark: isDark,
                      onTap: () {},
                    ),
                  ]),
                  
                  const SizedBox(height: 16),
                  
                  // Bagian 3: Dukungan & Bantuan
                  _buildCardGroup(isDark, [
                    _buildSettingsItem(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & Support',
                      isDark: isDark,
                      onTap: () {},
                    ),
                    _buildSettingsItem(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Contact us',
                      isDark: isDark,
                      onTap: () {},
                    ),
                    _buildSettingsItem(
                      icon: Icons.lock_outline_rounded,
                      title: 'Privacy policy',
                      isDark: isDark,
                      onTap: () {},
                    ),
                  ]),
                  
                  const SizedBox(height: 16),
                  
                  // Bagian 4: Menu Admin (Jika ada) & Logout
                  _buildCardGroup(isDark, [
                    if (role == 'admin') ...[

                      _buildSettingsItem(
                        icon: Icons.travel_explore_rounded,
                        title: 'scanner'.tr,
                        isDark: isDark,
                        onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScanScreen()));
                        },
                      ),
                      _buildSettingsItem(
                        icon: Icons.admin_panel_settings_rounded,
                        title: 'admin_panel'.tr,
                        isDark: isDark,
                        onTap: () {
                           Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminListScreen()));
                        },
                      ),
                    ],
                    _buildSettingsItem(
                      icon: Icons.logout_rounded,
                      title: 'logout'.tr,
                      isDark: isDark,
                      isDestructive: true,
                      onTap: () async {
                        await _auth.signOut();
                      },
                    ),
                  ]),
                  
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        );
      }
    );
  }

  // Widget bantuan untuk mengelompokkan item dalam Card/Container melengkung
  Widget _buildCardGroup(bool isDark, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ]
      ),
      child: Column(
        children: children,
      ),
    );
  }

  // Widget bantuan untuk setiap item menu
  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required bool isDark,
    String? trailingText,
    Widget? trailing,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDestructive 
                    ? AppColors.error.withOpacity(0.1) 
                    : (isDark ? AppColors.surfaceVarD : AppColors.surfaceVarL),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon, 
                size: 22, 
                color: isDestructive 
                    ? AppColors.error 
                    : (isDark ? AppColors.textPrimD : AppColors.textPrimL)
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.dmSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDestructive 
                      ? AppColors.error 
                      : (isDark ? AppColors.textPrimD : AppColors.textPrimL),
                ),
              ),
            ),
            if (trailing != null)
              trailing
            else if (trailingText != null)
              Text(
                trailingText,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
            if (trailingText == null && trailing == null && !isDestructive) ...[
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios_rounded, 
                  size: 16, 
                  color: isDark ? AppColors.textSecD : AppColors.textSecL),
            ]
          ],
        ),
      ),
    );
  }
}

// Custom Clipper untuk membuat latar belakang melengkung
class _HeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 60);
    // Membuat kurva yang melengkung ke bawah di tengah
    path.quadraticBezierTo(size.width / 2, size.height + 40, size.width, size.height - 60);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
