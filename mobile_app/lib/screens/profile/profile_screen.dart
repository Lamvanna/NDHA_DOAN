import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../providers/food_provider.dart';
import '../../providers/recognition_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/user_avatar.dart';
import '../auth/login_screen.dart';
import '../extra/about_app_screen.dart';
import '../extra/feedback_screen.dart';
import '../extra/help_guide_screen.dart';
import '../extra/terms_privacy_screen.dart';
import '../home/food_list_screen.dart';
import 'edit_profile_screen.dart';
import 'favorite_foods_screen.dart';
import 'notification_center_screen.dart';
import 'recognition_history_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final favProvider = context.watch<FavoriteProvider>();
    final foodProvider = context.watch<FoodProvider>();
    final recogProvider = context.watch<RecognitionProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final user = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2A4535) : const Color(0xFFEDEBE4);
    final primaryText = isDark ? Colors.white : const Color(0xFF19452D);
    final mutedText = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56);

    final recogCount = recogProvider.history.length;
    final favCount = favProvider.favorites.length;
    final totalFoodsCount = foodProvider.allFoods.length;
    final joinedLabel = user?.createdAt != null
        ? 'Tháng ${user!.createdAt!.month}/${user.createdAt!.year}'
        : (user != null ? 'Thành viên' : 'Khách');
    final subInfoText = (user?.phone != null && user!.phone!.isNotEmpty)
        ? user.phone!
        : 'Đồng bằng sông Cửu Long';

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Soft decorative green wash at top-right (consistent with Home & Explore)
          Positioned(
            top: -20,
            right: -20,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 150,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, -0.6),
                    radius: 1.1,
                    colors: [
                      const Color(0xFFCDE2D1).withOpacity(isDark ? 0.15 : 0.45),
                      const Color(0xFFE2EFE4).withOpacity(isDark ? 0.05 : 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==========================================
                  // 1. TOP HEADER: LOGO PLACEHOLDER & SETTINGS
                  // ==========================================
                  _buildTopHeader(context, isDark, mutedText),
                  const SizedBox(height: 14),

                  // ==========================================
                  // 2. USER PROFILE CARD + 4-STAT STRIP
                  // ==========================================
                  _buildUserProfileCard(
                    context: context,
                    userName: user?.fullName.isNotEmpty == true ? user!.fullName : 'Khách Trải Nghiệm',
                    email: user?.email.isNotEmpty == true ? user!.email : 'Đăng nhập để đồng bộ dữ liệu',
                    subInfoText: subInfoText,
                    joinedLabel: joinedLabel,
                    isLoggedIn: user != null,
                    recogCount: recogCount,
                    favCount: favCount,
                    totalFoodsCount: totalFoodsCount,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  const SizedBox(height: 18),

                  // ==========================================
                  // 3. "HOẠT ĐỘNG CỦA TÔI" SECTION
                  // ==========================================
                  _buildActivitySection(
                    context: context,
                    recogCount: recogCount,
                    favCount: favCount,
                    unreadNotifCount: notifProvider.unreadCount,
                    totalNotifCount: notifProvider.totalCount,
                    isDark: isDark,
                    primaryText: primaryText,
                  ),
                  const SizedBox(height: 18),

                  // ==========================================
                  // 4. MAIN MENU & PREFERENCES CARD
                  // ==========================================
                  _buildMenuCard(
                    context: context,
                    isLoggedIn: user != null,
                    recogCount: recogCount,
                    favCount: favCount,
                    authProvider: authProvider,
                    themeProvider: themeProvider,
                    isDark: isDark,
                    cardBg: cardBg,
                    borderColor: borderColor,
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  const SizedBox(height: 16),

                  // ==========================================
                  // 5. BOTTOM PROMO BANNER (ICON PLACEHOLDER)
                  // ==========================================
                  _buildBottomPromoBanner(context, isDark, primaryText, mutedText),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader(BuildContext context, bool isDark, Color mutedText) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                // App Logo
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/images/Logo.png',
                    width: 54,
                    height: 54,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Text(
                              'Mekong ',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                                color: Color(0xFF28613F),
                              ),
                            ),
                            Text(
                              'Food AI',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                                color: Color(0xFFF39A35),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Khám phá ẩm thực Đồng bằng sông Cửu Long',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: mutedText,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? Colors.white : const Color(0xFF28613F),
              size: 26,
            ),
            tooltip: 'Cài đặt hệ thống',
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfileCard({
    required BuildContext context,
    required String userName,
    required String email,
    required String subInfoText,
    required String joinedLabel,
    required bool isLoggedIn,
    required int recogCount,
    required int favCount,
    required int totalFoodsCount,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar Placeholder with camera badge
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => isLoggedIn ? const EditProfileScreen() : const LoginScreen(),
                      ),
                    );
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const UserAvatar(size: 68, borderWidth: 1.5),
                      Positioned(
                        bottom: 0,
                        right: -2,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFF28613F),
                            shape: BoxShape.circle,
                            border: Border.all(color: cardBg, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // User details + Edit button
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    userName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: primaryText,
                                    ),
                                  ),
                                ),
                                if (isLoggedIn) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.verified_rounded,
                                    color: Color(0xFF28613F),
                                    size: 16,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => isLoggedIn ? const EditProfileScreen() : const LoginScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF28613F),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLoggedIn ? Icons.edit_rounded : Icons.login_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isLoggedIn ? 'Chỉnh sửa' : 'Đăng nhập',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.mail_outline_rounded, size: 14, color: mutedText),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: mutedText),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 14, color: mutedText),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              subInfoText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: mutedText),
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

          // 4-Stat Strip at bottom of card
          Container(
            margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF16291E) : const Color(0xFFEEF6EB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  _buildMiniStat(
                    icon: Icons.restaurant_menu_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    value: '$totalFoodsCount',
                    label: 'Đặc sản',
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  _buildStatDivider(isDark),
                  _buildMiniStat(
                    icon: Icons.restaurant_rounded,
                    iconColor: const Color(0xFF79543A),
                    value: '$recogCount',
                    label: 'Lượt nhận dạng',
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  _buildStatDivider(isDark),
                  _buildMiniStat(
                    icon: Icons.favorite_rounded,
                    iconColor: const Color(0xFFEF4444),
                    value: '$favCount',
                    label: 'Món yêu thích',
                    primaryText: primaryText,
                    mutedText: mutedText,
                  ),
                  _buildStatDivider(isDark),
                  _buildMiniStat(
                    icon: Icons.calendar_month_rounded,
                    iconColor: const Color(0xFF28613F),
                    value: isLoggedIn ? 'Tham gia từ' : 'Trạng thái',
                    label: joinedLabel,
                    primaryText: primaryText,
                    mutedText: mutedText,
                    isCompactValue: true,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider(bool isDark) {
    return VerticalDivider(
      width: 1,
      thickness: 1,
      indent: 6,
      endIndent: 6,
      color: isDark ? const Color(0xFF2A4535) : const Color(0xFFD5E4D0),
    );
  }

  Widget _buildMiniStat({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required Color primaryText,
    required Color mutedText,
    bool isCompactValue = false,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 19),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isCompactValue ? 10.5 : 13,
                  fontWeight: isCompactValue ? FontWeight.w600 : FontWeight.w800,
                  color: primaryText,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: mutedText,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivitySection({
    required BuildContext context,
    required int recogCount,
    required int favCount,
    required int unreadNotifCount,
    required int totalNotifCount,
    required bool isDark,
    required Color primaryText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: Color(0xFF28613F), size: 22),
                  const SizedBox(width: 6),
                  Text(
                    'Hoạt động của tôi',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RecognitionHistoryScreen()),
                  );
                },
                child: const Row(
                  children: [
                    Text(
                      'Xem tất cả',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF28613F),
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF28613F)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildActivityTile(
                icon: Icons.camera_alt_rounded,
                iconColor: const Color(0xFF28613F),
                bgColor: isDark ? const Color(0xFF1B3024) : const Color(0xFFF0F7EE),
                borderColor: isDark ? const Color(0xFF2A4535) : const Color(0xFFDCEBD7),
                title: 'Lịch sử\nnhận dạng',
                subtitle: '$recogCount lần',
                subtitleColor: const Color(0xFF28613F),
                primaryText: primaryText,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RecognitionHistoryScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
              _buildActivityTile(
                icon: Icons.favorite_rounded,
                iconColor: const Color(0xFFEF6C4D),
                bgColor: isDark ? const Color(0xFF2D2420) : const Color(0xFFFDF2EA),
                borderColor: isDark ? const Color(0xFF47362D) : const Color(0xFFF6DFCF),
                title: 'Món ăn\nyêu thích',
                subtitle: '$favCount món',
                subtitleColor: const Color(0xFFD95B38),
                primaryText: primaryText,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FavoriteFoodsScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
              _buildActivityTile(
                icon: Icons.bookmark_rounded,
                iconColor: const Color(0xFF79543A),
                bgColor: isDark ? const Color(0xFF2B251E) : const Color(0xFFFBF3E6),
                borderColor: isDark ? const Color(0xFF443A2E) : const Color(0xFFF1E2C9),
                title: 'Bộ sưu\ntập',
                subtitle: '$favCount đã lưu',
                subtitleColor: isDark ? const Color(0xFFD4A373) : const Color(0xFF79543A),
                primaryText: primaryText,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FavoriteFoodsScreen()),
                  );
                },
              ),
              const SizedBox(width: 8),
              _buildActivityTile(
                icon: Icons.notifications_rounded,
                iconColor: const Color(0xFF28613F),
                bgColor: isDark ? const Color(0xFF1B3024) : const Color(0xFFF0F7EE),
                borderColor: isDark ? const Color(0xFF2A4535) : const Color(0xFFDCEBD7),
                title: 'Thông\nbáo',
                subtitle: unreadNotifCount > 0 ? '$unreadNotifCount chưa đọc' : '$totalNotifCount thông báo',
                subtitleColor: unreadNotifCount > 0 ? const Color(0xFFEF4444) : const Color(0xFF28613F),
                primaryText: primaryText,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationCenterScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTile({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required String title,
    required String subtitle,
    required Color subtitleColor,
    required Color primaryText,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 26),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required BuildContext context,
    required bool isLoggedIn,
    required int recogCount,
    required int favCount,
    required AuthProvider authProvider,
    required ThemeProvider themeProvider,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    final languageLabel = themeProvider.currentLanguage == 'km'
        ? 'ភាសាខ្មែរ'
        : themeProvider.currentLanguage == 'en'
            ? 'English'
            : 'Tiếng Việt';

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildMenuRow(
            icon: Icons.person_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Hồ sơ cá nhân',
            primaryText: primaryText,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => isLoggedIn ? const EditProfileScreen() : const LoginScreen(),
                ),
              );
            },
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.bar_chart_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Thống kê của tôi',
            primaryText: primaryText,
            onTap: () => _showStatsSheet(context, recogCount, favCount, isDark, primaryText, mutedText),
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.emoji_events_rounded,
            iconColor: const Color(0xFFF59E0B),
            title: 'Thành tích & Huy hiệu',
            primaryText: primaryText,
            badgeText: 'Mới',
            onTap: () => _showAchievementsSheet(context, recogCount, favCount, isDark, primaryText, mutedText),
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.chat_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Gửi phản hồi',
            primaryText: primaryText,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackScreen()));
            },
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.help_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Trợ giúp và hướng dẫn',
            primaryText: primaryText,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpGuideScreen()));
            },
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.verified_user_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Điều khoản và chính sách bảo mật',
            primaryText: primaryText,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsPrivacyScreen()));
            },
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: Icons.language_rounded,
            iconColor: const Color(0xFF28613F),
            title: 'Ngôn ngữ',
            primaryText: primaryText,
            trailingText: languageLabel,
            mutedText: mutedText,
            onTap: () => _showLanguageDialog(context, themeProvider),
          ),
          _buildDivider(isDark),
          // Giao diện (Theme Switch matching Sun/Moon pill in mockup)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                const Icon(Icons.dark_mode_rounded, color: Color(0xFF28613F), size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Giao diện',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: primaryText,
                    ),
                  ),
                ),
                _buildThemePillToggle(themeProvider),
              ],
            ),
          ),
          _buildDivider(isDark),
          _buildMenuRow(
            icon: isLoggedIn ? Icons.logout_rounded : Icons.login_rounded,
            iconColor: isLoggedIn ? const Color(0xFFEF4444) : const Color(0xFF28613F),
            title: isLoggedIn ? 'Đăng xuất' : 'Đăng nhập / Đăng ký',
            primaryText: isLoggedIn ? const Color(0xFFEF4444) : const Color(0xFF28613F),
            showChevron: false,
            onTap: () {
              if (!isLoggedIn) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                return;
              }
              _confirmLogout(context, authProvider);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 0.8,
      indent: 52,
      endIndent: 16,
      color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF0EFEA),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required Color primaryText,
    required VoidCallback onTap,
    String? badgeText,
    String? trailingText,
    Color? mutedText,
    bool showChevron = true,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: primaryText,
                ),
              ),
            ),
            if (badgeText != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5A623),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: TextStyle(
                  fontSize: 13,
                  color: mutedText ?? Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (showChevron)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Colors.grey.shade500,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemePillToggle(ThemeProvider themeProvider) {
    final isDarkMode = themeProvider.isDarkMode;
    return GestureDetector(
      onTap: () => themeProvider.toggleTheme(!isDarkMode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 64,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: const Color(0xFF28613F),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 5),
                  child: Icon(
                    Icons.wb_sunny_rounded,
                    size: 14,
                    color: isDarkMode ? Colors.white54 : Colors.transparent,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Icon(
                    Icons.nightlight_round,
                    size: 14,
                    color: isDarkMode ? Colors.transparent : Colors.white70,
                  ),
                ),
              ],
            ),
            AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: isDarkMode ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF43A047) : const Color(0xFFF5A623),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isDarkMode ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPromoBanner(
    BuildContext context,
    bool isDark,
    Color primaryText,
    Color mutedText,
  ) {
    return InkWell(
      onTap: () {
        context.read<FoodProvider>().applyPresetFilter(isKhmer: true);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const FoodListScreen(initialTitle: 'Món ăn Khmer'),
          ),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF1E3326), const Color(0xFF243B2B)]
                : [const Color(0xFFF0F7EC), const Color(0xFFFBF3E4)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF28613F).withOpacity(0.18),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mekong Food AI',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      fontStyle: FontStyle.italic,
                      color: Color(0xFF28613F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cùng khám phá ẩm thực\nvăn hóa Khmer Nam Bộ ♡',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : const Color(0xFF543926),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Placeholder area for temple illustration (user will add image later)
            Container(
              width: 72,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFF28613F).withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF28613F).withOpacity(0.15),
                ),
              ),
              child: Icon(
                Icons.temple_buddhist_rounded,
                size: 32,
                color: const Color(0xFFF39A35).withOpacity(0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản Mekong Food AI?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              authProvider.logout();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Đã đăng xuất tài khoản.')),
              );
            },
            child: const Text('Đăng xuất', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chọn ngôn ngữ'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption(ctx, themeProvider, 'vi', 'Tiếng Việt (Mặc định)'),
            _buildLanguageOption(ctx, themeProvider, 'km', 'ភាសាខ្មែរ (Tiếng Khmer Nam Bộ)'),
            _buildLanguageOption(ctx, themeProvider, 'en', 'English (Tiếng Anh)'),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(
    BuildContext dialogCtx,
    ThemeProvider themeProvider,
    String code,
    String label,
  ) {
    final isSelected = themeProvider.currentLanguage == code;
    return ListTile(
      title: Text(label),
      leading: Icon(
        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
        color: AppTheme.primaryGreen,
      ),
      onTap: () {
        themeProvider.setLanguage(code);
        Navigator.pop(dialogCtx);
      },
    );
  }

  void _showStatsSheet(
    BuildContext context,
    int recogCount,
    int favCount,
    bool isDark,
    Color primaryText,
    Color mutedText,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E3326) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Thống kê của tôi',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: primaryText),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF28613F)),
              title: Text('Tổng lượt nhận dạng AI', style: TextStyle(color: primaryText, fontWeight: FontWeight.w600)),
              trailing: Text('$recogCount lần', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.favorite_rounded, color: Color(0xFFEF4444)),
              title: Text('Món ăn đã yêu thích', style: TextStyle(color: primaryText, fontWeight: FontWeight.w600)),
              trailing: Text('$favCount món', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Color(0xFFF39A35)),
              title: Text('Thông tin ứng dụng', style: TextStyle(color: primaryText, fontWeight: FontWeight.w600)),
              subtitle: Text('Xem chi tiết đồ án Mekong Food AI', style: TextStyle(color: mutedText, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAchievementsSheet(
    BuildContext context,
    int recogCount,
    int favCount,
    bool isDark,
    Color primaryText,
    Color mutedText,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E3326) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Thành tích & Huy hiệu',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: primaryText),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 28),
              title: Text('Người khám phá miền Tây', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold)),
              subtitle: Text('Đã tham gia cùng Mekong Food AI ($recogCount lượt nhận dạng)', style: TextStyle(color: mutedText, fontSize: 12)),
              trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFF28613F)),
            ),
            ListTile(
              leading: Icon(
                Icons.temple_buddhist_rounded,
                color: favCount > 0 ? const Color(0xFFF39A35) : Colors.grey,
                size: 28,
              ),
              title: Text('Tín đồ ẩm thực Khmer', style: TextStyle(color: primaryText, fontWeight: FontWeight.bold)),
              subtitle: Text('Lưu ít nhất 1 món ăn vào yêu thích ($favCount đã lưu)', style: TextStyle(color: mutedText, fontSize: 12)),
              trailing: Icon(
                favCount > 0 ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                color: favCount > 0 ? const Color(0xFF28613F) : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
