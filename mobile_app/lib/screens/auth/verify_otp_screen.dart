import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import 'login_screen.dart';

class VerifyOtpScreen extends StatefulWidget {
  final String email;
  const VerifyOtpScreen({Key? key, required this.email}) : super(key: key);

  @override
  State<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends State<VerifyOtpScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isVerifying = false;

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _verifyOtp() {
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập đủ 6 chữ số mã OTP')),
      );
      return;
    }

    setState(() => _isVerifying = true);
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) {
        setState(() => _isVerifying = false);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Xác Thực Thành Công! 🎉', style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
            content: const Text('Tài khoản của bạn đã được xác minh thành công. Bạn có thể đăng nhập ngay bây giờ.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
                child: const Text('Đến Trang Đăng Nhập'),
              ),
            ],
          ),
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
    final boxFill = isDark ? const Color(0xFF1E3326) : Colors.white;
    final accentGreen = isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Xác Thực Tài Khoản')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              Icon(Icons.mark_email_read_rounded, size: 64, color: accentGreen),
              const SizedBox(height: 20),
              Text(
                'Nhập Mã Xác Thực OTP',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: titleColor),
              ),
              const SizedBox(height: 8),
              Text(
                'Mã xác minh 6 chữ số đã được gửi tới:\n${widget.email}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: mutedColor, height: 1.4),
              ),
              const SizedBox(height: 36),

              // 6 OTP Input Boxes (responsive for 360px+)
              Row(
                children: List.generate(6, (index) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(
                        height: 52,
                        child: TextField(
                          controller: _controllers[index],
                          focusNode: _focusNodes[index],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: titleColor),
                          decoration: InputDecoration(
                            counterText: '',
                            contentPadding: EdgeInsets.zero,
                            filled: true,
                            fillColor: boxFill,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onChanged: (val) {
                            if (val.isNotEmpty && index < 5) {
                              _focusNodes[index + 1].requestFocus();
                            } else if (val.isEmpty && index > 0) {
                              _focusNodes[index - 1].requestFocus();
                            }
                          },
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyOtp,
                  child: _isVerifying
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Xác Nhận'),
                ),
              ),
              const SizedBox(height: 24),

              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Mã OTP mới đã được gửi lại')),
                  );
                },
                child: Text('Gửi lại mã OTP (sau 45s)', style: TextStyle(color: accentGreen, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
