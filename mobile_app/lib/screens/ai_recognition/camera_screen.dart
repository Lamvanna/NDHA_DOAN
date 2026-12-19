import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import 'image_preview_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isOpeningCamera = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openDeviceCamera());
  }

  Future<void> _openDeviceCamera() async {
    if (_isOpeningCamera) return;
    setState(() {
      _isOpeningCamera = true;
      _errorMsg = null;
    });

    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
        maxWidth: 1280,
        maxHeight: 1280,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (photo != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ImagePreviewScreen(initialImagePath: photo.path, fromCamera: true),
          ),
        );
      } else if (mounted) {
        setState(() {
          _isOpeningCamera = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isOpeningCamera = false;
          _errorMsg = 'Không thể mở máy ảnh trực tiếp trên thiết bị này.';
        });
      }
    }
  }

  Future<void> _pickFromGalleryFallback() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (photo != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ImagePreviewScreen(initialImagePath: photo.path, fromCamera: false),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể mở thư viện ảnh: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Viewfinder / Recovery Options
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Container(
                width: 300,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF14241B),
                  border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.75), width: 1.6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _isOpeningCamera
                    ? const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: AppTheme.primaryGreen),
                          SizedBox(height: 16),
                          Text(
                            'Đang bật máy ảnh...',
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.camera_alt_rounded, color: AppTheme.primaryGreen, size: 44),
                          const SizedBox(height: 12),
                          Text(
                            _errorMsg ?? 'Bạn đã đóng máy ảnh',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Chọn chụp lại bằng camera hoặc lấy ảnh món ăn từ thư viện máy.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.35),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _openDeviceCamera,
                              icon: const Icon(Icons.camera_alt_rounded, size: 18),
                              label: const Text('Mở Lại Máy Ảnh'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _pickFromGalleryFallback,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white38),
                              ),
                              icon: const Icon(Icons.photo_library_rounded, size: 18),
                              label: const Text('Chọn Từ Bộ Sưu Tập'),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          // Top Bar
          Positioned(
            top: 48,
            left: 20,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
