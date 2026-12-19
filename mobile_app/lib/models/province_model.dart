class ProvinceModel {
  final int id;
  final String name;
  final String slug;
  final String region;
  final String? specialtyOverview;
  final int foodsCount;

  ProvinceModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.region,
    this.specialtyOverview,
    this.foodsCount = 0,
  });

  factory ProvinceModel.fromJson(Map<String, dynamic> json) {
    return ProvinceModel(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      region: json['region'] ?? 'Đồng bằng sông Cửu Long',
      specialtyOverview: json['specialty_overview'],
      foodsCount: json['foods_count'] ?? 0,
    );
  }
}
