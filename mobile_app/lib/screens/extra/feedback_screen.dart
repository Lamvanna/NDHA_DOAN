import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../services/api_service.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({Key? key}) : super(key: key);

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 5;
  final _commentController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _commentController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập nội dung góp ý')),
      );
      return;
    }

    setState(() => _isSending = true);
    final apiService = context.read<ApiService>();

    try {
      await apiService.sendFeedback(
        comment,
        rating: _rating,
        contactEmail: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      );

      if (mounted) {
        setState(() => _isSending = false);
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Cảm Ơn Bạn! ❤️', style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
            content: const Text('Ý kiến đóng góp quý báu của bạn đã được gửi đến máy chủ Backend và lưu trữ thành công.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Đóng'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể gửi phản hồi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedText = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Gửi Phản Hồi & Đóng Góp')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ý Kiến Của Bạn Rất Quan Trọng 💬',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryText),
            ),
            const SizedBox(height: 6),
            Text(
              'Hãy đánh giá độ chính xác của AI hoặc đề xuất bổ sung thêm các món ăn đặc sản miền Tây mà bạn yêu thích.',
              style: TextStyle(fontSize: 13, color: mutedText, height: 1.4),
            ),
            const SizedBox(height: 24),

            // Star Rating
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: Colors.amber,
                      size: 38,
                    ),
                    onPressed: () => setState(() => _rating = index + 1),
                  );
                }),
              ),
            ),
            Center(
              child: Text(
                '$_rating / 5 Sao',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber, fontSize: 14),
              ),
            ),
            const SizedBox(height: 24),

            // Email
            Text('Email phản hồi (tùy chọn)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: primaryText)),
            const SizedBox(height: 6),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'name@example.com'),
            ),
            const SizedBox(height: 18),

            // Comment
            Text('Nội dung góp ý *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: primaryText)),
            const SizedBox(height: 6),
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Mô tả nhận xét, góp ý hoặc báo cáo kết quả nhận dạng chưa chính xác...',
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSending ? null : _submitFeedback,
                child: _isSending
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Gửi Phản Hồi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
