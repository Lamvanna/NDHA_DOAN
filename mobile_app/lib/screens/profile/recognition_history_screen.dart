import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../config/api_constants.dart';
import '../../providers/recognition_provider.dart';
import '../ai_recognition/ai_center_screen.dart';
import '../ai_recognition/recognition_failed_screen.dart';
import '../ai_recognition/recognition_result_screen.dart';
import '../food_detail/food_detail_screen.dart';

class RecognitionHistoryScreen extends StatefulWidget {
  const RecognitionHistoryScreen({Key? key}) : super(key: key);

  @override
  State<RecognitionHistoryScreen> createState() => _RecognitionHistoryScreenState();
}

class _RecognitionHistoryScreenState extends State<RecognitionHistoryScreen> {
  int? _loadingId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RecognitionProvider>().loadHistory();
    });
  }

  Future<void> _openHistoryItem({
    required int id,
    required int? foodId,
    required String name,
    required String percentage,
    required String imgUrl,
  }) async {
    if (_loadingId != null) return;
    setState(() => _loadingId = id);
    final detail = await context.read<RecognitionProvider>().fetchHistoryDetail(id);
    if (!mounted) return;
    setState(() => _loadingId = null);

    if (detail != null) {
      final resolvedImg = imgUrl.isNotEmpty ? imgUrl : detail.inputImageUrl;
      if (detail.status == 'SUCCESS' && detail.predictedFood != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RecognitionResultScreen(
              result: detail,
              imagePath: resolvedImg,
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RecognitionFailedScreen(
              imagePath: resolvedImg,
              reason: 'Độ tin cậy đạt $percentage. Dưới đây là các món ăn gần nhất từ lịch sử phân tích.',
              topPredictions: detail.topPredictions,
            ),
          ),
        );
      }
      return;
    }

    if (foodId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FoodDetailScreen(foodId: foodId)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kết quả nhận dạng: $name ($percentage)')),
      );
    }
  }

  void _confirmClearAll() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa toàn bộ lịch sử?'),
        content: const Text('Thao tác này sẽ xóa tất cả nhật ký nhận dạng AI của bạn và không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await context.read<RecognitionProvider>().clearAllHistory();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(success ? 'Đã xóa toàn bộ lịch sử nhận dạng.' : 'Có lỗi khi xóa lịch sử.')),
                );
              }
            },
            child: const Text('Xóa Tất Cả', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteSingle(int id, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa bản ghi này?'),
        content: Text('Bạn có chắc muốn xóa bản ghi nhận dạng "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              await context.read<RecognitionProvider>().deleteHistoryItem(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã xóa bản ghi thành công.')),
                );
              }
            },
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recogProvider = context.watch<RecognitionProvider>();
    final history = recogProvider.history;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final textColor = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text('Lịch Sử Nhận Dạng (${history.length})'),
        actions: [
          if (history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Xóa toàn bộ lịch sử',
              onPressed: _confirmClearAll,
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryGreen,
        onRefresh: () => recogProvider.loadHistory(),
        child: history.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E3326) : AppTheme.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.history_toggle_off_rounded, size: 50, color: AppTheme.primaryGreen),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Chưa có lịch sử nhận dạng nào',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: textColor),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Hãy chụp ảnh món ăn đầu tiên để lưu lại nhật ký ẩm thực Đồng bằng sông Cửu Long của bạn.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: mutedColor, fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const AICenterScreen()));
                          },
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Nhận Dạng Món Ăn Ngay'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: history.length,
                itemBuilder: (context, index) {
                  final item = history[index];
                  final id = item['id'] as int? ?? index;
                  final foodId = item['food_id'] as int?;
                  final name = item['class_name_vn'] ?? item['predicted_label'] ?? 'Món ăn';
                  final percentage = item['percentage'] ?? '0%';
                  final isSuccess = item['status'] == 'SUCCESS';

                  String formattedDate = '';
                  if (item['created_at'] != null) {
                    try {
                      final dt = DateTime.parse(item['created_at']);
                      formattedDate = DateFormat('dd/MM/yyyy • HH:mm').format(dt);
                    } catch (_) {}
                  }

                  String imgUrl = item['input_image_url'] ?? '';
                  if (imgUrl.startsWith('/')) {
                    imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
                  }

                  return Dismissible(
                    key: Key('history_$id'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade400,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
                    ),
                    confirmDismiss: (direction) async {
                      _confirmDeleteSingle(id, name);
                      return false;
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? const Color(0xFF2E4B39) : Colors.transparent),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        onTap: () => _openHistoryItem(
                          id: id,
                          foodId: foodId,
                          name: name,
                          percentage: percentage,
                          imgUrl: imgUrl,
                        ),
                        leading: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: isDark ? const Color(0xFF14241B) : AppTheme.primaryLight,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: imgUrl.isNotEmpty
                              ? Image.network(
                                  imgUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.fastfood, color: AppTheme.primaryGreen),
                                )
                              : const Icon(Icons.fastfood, color: AppTheme.primaryGreen),
                        ),
                        title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: textColor)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isSuccess
                                        ? (isDark ? const Color(0xFF19452D) : AppTheme.primaryLight)
                                        : Colors.amber.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    percentage,
                                    style: TextStyle(
                                      color: isSuccess
                                          ? (isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen)
                                          : Colors.orange.shade900,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isSuccess ? 'Thành công' : 'Độ tin cậy thấp',
                                  style: TextStyle(
                                    color: isSuccess ? textColor : Colors.orange.shade800,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            if (formattedDate.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(formattedDate, style: TextStyle(color: mutedColor, fontSize: 10.5)),
                              ),
                          ],
                        ),
                        trailing: _loadingId == id
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryGreen),
                              )
                            : IconButton(
                                icon: Icon(Icons.delete_outline_rounded, color: mutedColor, size: 20),
                                tooltip: 'Xóa bản ghi',
                                onPressed: () => _confirmDeleteSingle(id, name),
                              ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
