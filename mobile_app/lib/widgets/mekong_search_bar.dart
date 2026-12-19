import 'package:flutter/material.dart';
import '../screens/ai_recognition/ai_center_screen.dart';
import '../screens/home/filter_sort_dialog.dart';
import '../screens/home/search_screen.dart';

/// Shared pill-shaped inline search bar with configurable camera or filter action.
class MekongSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilter;
  final bool useCameraButton;
  final String hintText;

  const MekongSearchBar({
    Key? key,
    this.controller,
    this.onChanged,
    this.onClear,
    this.onFilterTap,
    this.hasActiveFilter = false,
    this.useCameraButton = false,
    this.hintText = 'Tìm kiếm món ăn, địa phương...',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);
    final hintColor = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF6B7280);
    final hasText = controller != null && controller!.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        height: 52,
        padding: const EdgeInsets.only(left: 16, right: 7),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3326) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark
                ? const Color(0xFF335541)
                : const Color(0xFF28613F).withOpacity(0.16),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF28613F).withOpacity(isDark ? 0.18 : 0.08),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.15 : 0.03),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: onChanged != null
                  ? TextField(
                      controller: controller,
                      onChanged: onChanged,
                      style: TextStyle(fontSize: 13.5, color: textColor, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        hintText: hintText,
                        hintStyle: TextStyle(color: hintColor, fontSize: 13.5, fontWeight: FontWeight.w500),
                        filled: false,
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    )
                  : GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SearchScreen()),
                        );
                      },
                      child: Text(
                        hintText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: hintColor, fontSize: 13.5, fontWeight: FontWeight.w500),
                      ),
                    ),
            ),
            if (hasText && onClear != null)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(Icons.close_rounded, size: 18, color: hintColor),
                onPressed: onClear,
              ),
            Container(
              width: 1,
              height: 22,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: isDark ? const Color(0xFF2E4D3B) : const Color(0xFFE5E7EB),
            ),
            GestureDetector(
              onTap: useCameraButton
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AICenterScreen()),
                      );
                    }
                  : (onFilterTap ??
                      () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (_) => const FilterSortDialog(),
                        );
                      }),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF28613F), Color(0xFF43A047)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        useCameraButton ? Icons.camera_enhance_rounded : Icons.tune_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  if (!useCameraButton && hasActiveFilter)
                    Positioned(
                      top: -1,
                      right: -1,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF39A35),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
