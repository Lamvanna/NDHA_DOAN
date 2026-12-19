import 'package:flutter/material.dart';
import '../models/recognition_result_model.dart';
import '../services/api_service.dart';

class RecognitionProvider extends ChangeNotifier {
  final ApiService _apiService;

  String? _selectedImagePath;
  bool _isAnalyzing = false;
  String _analysisStatusMessage = 'Đang khởi động phân tích...';
  double _analysisProgress = 0.0;
  RecognitionResultModel? _lastResult;
  String? _errorMessage;

  List<Map<String, dynamic>> _history = [];

  RecognitionProvider(this._apiService);

  String? get selectedImagePath => _selectedImagePath;
  bool get isAnalyzing => _isAnalyzing;
  String get analysisStatusMessage => _analysisStatusMessage;
  double get analysisProgress => _analysisProgress;
  RecognitionResultModel? get lastResult => _lastResult;
  String? get errorMessage => _errorMessage;
  List<Map<String, dynamic>> get history => _history;

  void setImagePath(String path) {
    _selectedImagePath = path;
    _lastResult = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> analyzeImage(String imagePath) async {
    _selectedImagePath = imagePath;
    _isAnalyzing = true;
    _errorMessage = null;
    _analysisProgress = 0.25;
    _analysisStatusMessage = 'Đang gửi ảnh lên mô hình AI MobileNetV3...';
    notifyListeners();

    try {
      final predictionFuture = _apiService.predictFoodImage(imagePath);
      await Future.delayed(const Duration(milliseconds: 220));
      if (_isAnalyzing) {
        _analysisProgress = 0.65;
        _analysisStatusMessage = 'Đang trích xuất đặc trưng và đối chiếu 25 đặc sản...';
        notifyListeners();
      }

      final result = await predictionFuture;
      _analysisProgress = 1.0;
      _analysisStatusMessage = 'Hoàn tất nhận dạng!';
      _lastResult = result;
      _isAnalyzing = false;
      notifyListeners();

      loadHistory();
      return true;
    } catch (e) {
      _isAnalyzing = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> loadHistory() async {
    try {
      _history = await _apiService.getRecognitionHistory();
      notifyListeners();
    } catch (_) {}
  }

  Future<RecognitionResultModel?> fetchHistoryDetail(int id) async {
    return _apiService.getRecognitionDetail(id);
  }

  Future<bool> deleteHistoryItem(int id) async {
    final success = await _apiService.deleteRecognitionHistoryItem(id);
    if (success) {
      _history.removeWhere((item) => item['id'] == id);
      notifyListeners();
    }
    return success;
  }

  Future<bool> clearAllHistory() async {
    final success = await _apiService.clearRecognitionHistory();
    if (success) {
      _history.clear();
      notifyListeners();
    }
    return success;
  }

  void reset() {
    _selectedImagePath = null;
    _isAnalyzing = false;
    _lastResult = null;
    _errorMessage = null;
    _analysisProgress = 0.0;
    notifyListeners();
  }
}
