class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? icon;
  final String? description;
  final int foodsCount;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.icon,
    this.description,
    this.foodsCount = 0,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      icon: json['icon'],
      description: json['description'],
      foodsCount: json['foods_count'] ?? 0,
    );
  }
}
