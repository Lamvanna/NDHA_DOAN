class FoodImageModel {
  final int id;
  final String imageUrl;
  final String? caption;
  final bool isPrimary;

  FoodImageModel({
    required this.id,
    required this.imageUrl,
    this.caption,
    this.isPrimary = false,
  });

  factory FoodImageModel.fromJson(Map<String, dynamic> json) {
    return FoodImageModel(
      id: json['id'] ?? 0,
      imageUrl: json['image_url'] ?? '',
      caption: json['caption'],
      isPrimary: json['is_primary'] ?? false,
    );
  }
}

class IngredientModel {
  final int id;
  final String name;
  final String? type;
  final String? description;
  final String? quantity;
  final bool isKeyIngredient;

  IngredientModel({
    required this.id,
    required this.name,
    this.type,
    this.description,
    this.quantity,
    this.isKeyIngredient = false,
  });

  factory IngredientModel.fromJson(Map<String, dynamic> json) {
    return IngredientModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      type: json['type'],
      description: json['description'],
      quantity: json['quantity'],
      isKeyIngredient: json['is_key_ingredient'] ?? false,
    );
  }
}

class FoodModel {
  final int id;
  final String name;
  final String? khmerName;
  final String slug;
  final String aiClassLabel;
  final String shortDescription;
  final String description;
  final String? flavorProfile;
  final String? cookingGuide;
  final String? originHistory;
  final String? culturalSignificance;
  final String? priceRange;
  final String? servingStyle;
  final bool isKhmerSpecialty;
  final bool isFeatured;
  final int viewCount;
  final int recognitionCount;
  final int? categoryId;
  final String? categoryName;
  final int? provinceId;
  final String? provinceName;
  final String? primaryImage;
  final List<FoodImageModel> images;
  final List<IngredientModel> ingredients;
  bool isFavorite;

  FoodModel({
    required this.id,
    required this.name,
    this.khmerName,
    required this.slug,
    required this.aiClassLabel,
    required this.shortDescription,
    this.description = '',
    this.flavorProfile,
    this.cookingGuide,
    this.originHistory,
    this.culturalSignificance,
    this.priceRange,
    this.servingStyle,
    this.isKhmerSpecialty = false,
    this.isFeatured = false,
    this.viewCount = 0,
    this.recognitionCount = 0,
    this.categoryId,
    this.categoryName,
    this.provinceId,
    this.provinceName,
    this.primaryImage,
    this.images = const [],
    this.ingredients = const [],
    this.isFavorite = false,
  });

  factory FoodModel.fromJson(Map<String, dynamic> json) {
    List<FoodImageModel> imgList = [];
    if (json['images'] != null) {
      imgList = (json['images'] as List).map((i) => FoodImageModel.fromJson(i)).toList();
    }

    List<IngredientModel> ingList = [];
    if (json['ingredients'] != null) {
      ingList = (json['ingredients'] as List).map((i) => IngredientModel.fromJson(i)).toList();
    }

    String? resolvedPrimary = json['primary_image'];
    if ((resolvedPrimary == null || resolvedPrimary.isEmpty) && imgList.isNotEmpty) {
      resolvedPrimary = imgList
          .firstWhere((i) => i.isPrimary, orElse: () => imgList.first)
          .imageUrl;
    }

    return FoodModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      khmerName: json['khmer_name'],
      slug: json['slug'] ?? '',
      aiClassLabel: json['ai_class_label'] ?? '',
      shortDescription: json['short_description'] ?? '',
      description: json['description'] ?? '',
      flavorProfile: json['flavor_profile'],
      cookingGuide: json['cooking_guide'],
      originHistory: json['origin_history'],
      culturalSignificance: json['cultural_significance'],
      priceRange: json['price_range'],
      servingStyle: json['serving_style'],
      isKhmerSpecialty: json['is_khmer_specialty'] ?? false,
      isFeatured: json['is_featured'] ?? false,
      viewCount: json['view_count'] ?? 0,
      recognitionCount: json['recognition_count'] ?? 0,
      categoryId: json['category_id'],
      categoryName: json['category_name'],
      provinceId: json['province_id'],
      provinceName: json['province_name'],
      primaryImage: resolvedPrimary,
      images: imgList,
      ingredients: ingList,
      isFavorite: json['is_favorite'] ?? false,
    );
  }
}
