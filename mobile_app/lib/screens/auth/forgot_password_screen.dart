import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import 'verify_otp_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  void _sendResetRequest() {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập địa chỉ email hợp lệ')),
      );
      return;
    }

    setState(() => _isLoading = true);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => VerifyOtpScreen(email: email)),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final titleColor = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Quên Mật Khẩu')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Khôi phục mật khẩu 🔐',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: titleColor),
              ),
              const SizedBox(height: 8),
              Text(
                'Nhập địa chỉ email liên kết với tài khoản của bạn để nhận mã xác thực OTP đặt lại mật khẩu.',
                style: TextStyle(fontSize: 13, color: mutedColor, height: 1.4),
              ),
              const SizedBox(height: 32),
              Text('Email khôi phục', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: titleColor)),
              const SizedBox(height: 6),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'name@example.com',
                  prefixIcon: Icon(Icons.email_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendResetRequest,
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Gửi Mã Xác Thực OTP'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
