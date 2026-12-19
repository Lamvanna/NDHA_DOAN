import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import 'analyzing_screen.dart';

class ImagePreviewScreen extends StatefulWidget {
  final String initialImagePath;
  final bool fromCamera;

  const ImagePreviewScreen({
    Key? key,
    required this.initialImagePath,
    this.fromCamera = false,
  }) : super(key: key);

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  late String _currentImagePath;
  late bool _isFromCamera;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _currentImagePath = widget.initialImagePath;
    _isFromCamera = widget.fromCamera;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (photo != null && mounted) {
        setState(() {
          _currentImagePath = photo.path;
          _isFromCamera = source == ImageSource.camera;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn ảnh: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = File(_currentImagePath);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text('Xem Trước Ảnh Món Ăn', style: TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFromCamera ? Icons.photo_library_rounded : Icons.camera_alt_rounded,
              color: Colors.white,
            ),
            tooltip: _isFromCamera ? 'Chọn từ bộ sưu tập' : 'Chụp bằng máy ảnh',
            onPressed: () => _pickPhoto(_isFromCamera ? ImageSource.gallery : ImageSource.camera),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Image Preview Area
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.white.withOpacity(0.08), blurRadius: 16),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: file.existsSync()
                    ? InteractiveViewer(
                        minScale: 0.9,
                        maxScale: 3.5,
                        child: Image.file(file, fit: BoxFit.contain, width: double.infinity),
                      )
                    : Container(
                        color: Colors.grey.shade900,
                        child: const Center(
                          child: Icon(Icons.broken_image_rounded, color: Colors.white54, size: 64),
                        ),
                      ),
              ),
            ),

            // Tip Banner
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.4)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.tips_and_updates_outlined, color: AppTheme.accentOrange, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Đảm bảo món ăn nằm giữa khung hình và đủ sáng để AI phân tích tốt nhất.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Actions
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.black,
              child: Row(
                children: [
                  // Retake / Repick Button
                  Expanded(
                    flex: 1,
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPhoto(_isFromCamera ? ImageSource.camera : ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: Icon(_isFromCamera ? Icons.camera_alt_rounded : Icons.photo_library_rounded, size: 18),
                      label: Text(_isFromCamera ? 'Chụp lại' : 'Đổi ảnh'),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Start AI Analysis Button
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: file.existsSync()
                          ? () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AnalyzingScreen(imagePath: _currentImagePath),
                                ),
                              );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                      label: const Text('Bắt Đầu Phân Tích', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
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
