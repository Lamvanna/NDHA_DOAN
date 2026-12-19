import 'food_model.dart';

class TopPredictionModel {
  final int rank;
  final int? foodId;
  final String classLabel;
  final String classNameVn;
  final String? nameKhmer;
  final double probability;
  final String percentage;
  final String? shortDescription;
  final String? provinceName;
  final String? imageUrl;

  TopPredictionModel({
    required this.rank,
    this.foodId,
    required this.classLabel,
    required this.classNameVn,
    this.nameKhmer,
    required this.probability,
    required this.percentage,
    this.shortDescription,
    this.provinceName,
    this.imageUrl,
  });

  factory TopPredictionModel.fromJson(Map<String, dynamic> json) {
    return TopPredictionModel(
      rank: json['rank'] ?? 1,
      foodId: json['food_id'],
      classLabel: json['class_label'] ?? '',
      classNameVn: json['class_name_vn'] ?? '',
      nameKhmer: json['name_khmer'],
      probability: (json['probability'] as num?)?.toDouble() ?? 0.0,
      percentage: json['percentage'] ?? '',
      shortDescription: json['short_description'],
      provinceName: json['province_name'],
      imageUrl: json['image_url'],
    );
  }
}

class RecognitionResultModel {
  final String status; // SUCCESS, LOW_CONFIDENCE, INVALID_IMAGE
  final double confidenceScore;
  final String percentage;
  final double inferenceTimeMs;
  final String modelVersion;
  final String inputImageUrl;
  final FoodModel? predictedFood;
  final List<TopPredictionModel> topPredictions;
  final String message;

  RecognitionResultModel({
    required this.status,
    required this.confidenceScore,
    required this.percentage,
    required this.inferenceTimeMs,
    required this.modelVersion,
    required this.inputImageUrl,
    this.predictedFood,
    this.topPredictions = const [],
    required this.message,
  });

  factory RecognitionResultModel.fromJson(Map<String, dynamic> json) {
    List<TopPredictionModel> topList = [];
    if (json['top_predictions'] != null) {
      topList = (json['top_predictions'] as List)
          .map((item) => TopPredictionModel.fromJson(item))
          .toList();
    }

    FoodModel? food;
    if (json['predicted_food'] != null) {
      food = FoodModel.fromJson(json['predicted_food']);
    }

    return RecognitionResultModel(
      status: json['status'] ?? 'SUCCESS',
      confidenceScore: (json['confidence_score'] as num?)?.toDouble() ?? 0.0,
      percentage: json['percentage'] ?? '0.0%',
      inferenceTimeMs: (json['inference_time_ms'] as num?)?.toDouble() ?? 0.0,
      modelVersion: json['model_version'] ?? 'MobileNetV3',
      inputImageUrl: json['input_image_url'] ?? '',
      predictedFood: food,
      topPredictions: topList,
      message: json['message'] ?? '',
    );
  }
}
