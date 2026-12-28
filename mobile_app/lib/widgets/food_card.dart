import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../config/api_constants.dart';
import '../models/food_model.dart';
import '../providers/favorite_provider.dart';
import '../screens/food_detail/food_detail_screen.dart';

class FoodCard extends StatelessWidget {
  final FoodModel food;
  final bool isHorizontal;
  final double width;

  const FoodCard({
    Key? key,
    required this.food,
    this.isHorizontal = false,
    this.width = 136,
  }) : super(key: key);

  String _formatViewCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final isFav = context.select<FavoriteProvider, bool>((p) => p.isFavorite(food.id));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : const Color(0xFFE9ECE6);
    final textColor = isDark ? Colors.white : const Color(0xFF1A2E22);
    final locationColor = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56);

    String imgUrl = food.primaryImage ?? '';
    if (imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
    }

    final double rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final String viewsStr = _formatViewCount(food.viewCount);

    return _ScaleTapCard(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FoodDetailScreen(foodId: food.id, initialFood: food)),
        );
      },
      child: Container(
        width: isHorizontal ? width : null,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : const Color(0xFF19452D).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Stack
            Stack(
              children: [
                Container(
                  height: isHorizontal ? 86 : 122,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF14241B) : const Color(0xFFF3F7F1),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? const Color(0xFF2A4535) : const Color(0xFFEDF2EA),
                        width: 0.8,
                      ),
                    ),
                  ),
                  child: Hero(
                    tag: 'food-img-${food.id}',
                    child: imgUrl.isNotEmpty
                        ? Image.network(
                            imgUrl,
                            fit: BoxFit.cover,
                            cacheWidth: isHorizontal ? 340 : 480,
                            gaplessPlayback: true,
                            frameBuilder: (context, child, frame, wasSync) {
                              if (wasSync) return child;
                              return AnimatedOpacity(
                                opacity: frame == null ? 0.0 : 1.0,
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                child: child,
                              );
                            },
                            errorBuilder: (_, __, ___) => _placeholderImage(),
                          )
                        : _placeholderImage(),
                  ),
                ),

                // Khmer specialty badge (only shown in larger grid cards to keep compact home strip clean)
                if (!isHorizontal && food.isKhmerSpecialty)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFF39A35).withOpacity(0.45)),
                      ),
                      child: const Text(
                        'Khmer Nam Bộ',
                        style: TextStyle(
                          color: Color(0xFF8C4A19),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

                // Favorite Button (Clean white circle with heart)
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: () => context.read<FavoriteProvider>().toggleFavorite(food),
                    child: Container(
                      width: isHorizontal ? 24 : 28,
                      height: isHorizontal ? 24 : 28,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E3326).withOpacity(0.92) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.14),
                            blurRadius: 5,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? const Color(0xFFEF4444) : const Color(0xFFB91C1C),
                          size: isHorizontal ? 14 : 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Food Details
            Expanded(
              child: Padding(
                padding: isHorizontal
                    ? const EdgeInsets.fromLTRB(8, 7, 8, 7)
                    : const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: isHorizontal ? 12.5 : 13.5,
                        color: textColor,
                        letterSpacing: -0.1,
                      ),
                    ),
                    if (!isHorizontal && food.khmerName != null && food.khmerName!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          food.khmerName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? const Color(0xFFD4A373) : const Color(0xFF8B5E3C),
                            fontSize: 10.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 12, color: Color(0xFFEF4444)),
                        const SizedBox(width: 2.5),
                        Expanded(
                          child: Text(
                            food.provinceName ?? 'Sóc Trăng',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: locationColor,
                              fontSize: isHorizontal ? 10.5 : 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 13.5, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 2),
                        Text(
                          rating.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: isHorizontal ? 10.5 : 11.5,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '($viewsStr lượt xem)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isHorizontal ? 9.5 : 10.5,
                              color: locationColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderImage() {
    return Center(
      child: Icon(Icons.restaurant_rounded, size: 32, color: AppTheme.primaryGreen.withOpacity(0.4)),
    );
  }
}

class _ScaleTapCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _ScaleTapCard({required this.child, required this.onTap});

  @override
  State<_ScaleTapCard> createState() => _ScaleTapCardState();
}

class _ScaleTapCardState extends State<_ScaleTapCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      onTapDown: (_) => reduceMotion ? null : setState(() => _pressed = true),
      onTapUp: (_) => _pressed ? setState(() => _pressed = false) : null,
      onTapCancel: () => _pressed ? setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
