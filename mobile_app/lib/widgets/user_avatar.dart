import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_constants.dart';
import '../providers/auth_provider.dart';

/// Displays the signed-in user's circular avatar, defaulting to the bundled
/// Mekong/Khmer portrait asset when no custom server avatar is configured.
class UserAvatar extends StatelessWidget {
  static const String defaultAvatarAsset = 'assets/images/Hình đại diện.jpg';

  final double size;
  final double borderWidth;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    this.size = 38,
    this.borderWidth = 1.2,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E3326) : const Color(0xFFE8F1E5);

    Widget content;
    if (user == null) {
      content = Center(
        child: Icon(
          Icons.person_outline_rounded,
          color: const Color(0xFF28613F),
          size: size * 0.56,
        ),
      );
    } else {
      final rawUrl = user.avatarUrl?.trim() ?? '';
      if (rawUrl.startsWith('http') || rawUrl.startsWith('/')) {
        final fullUrl = rawUrl.startsWith('/') ? '${ApiConstants.serverOrigin}$rawUrl' : rawUrl;
        content = Image.network(
          fullUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, __, ___) => _defaultAssetImage(),
        );
      } else if (rawUrl.startsWith('assets/')) {
        content = Image.asset(
          rawUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (_, __, ___) => _defaultAssetImage(),
        );
      } else {
        content = _defaultAssetImage();
      }
    }

    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF28613F).withValues(alpha: 0.3),
          width: borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipOval(child: content),
    );

    if (onTap == null) return avatar;
    return GestureDetector(onTap: onTap, child: avatar);
  }

  Widget _defaultAssetImage() {
    return Image.asset(
      defaultAvatarAsset,
      width: size,
      height: size,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
    );
  }
}
