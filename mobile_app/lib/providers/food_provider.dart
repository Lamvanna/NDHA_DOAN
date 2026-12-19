import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/category_model.dart';
import '../models/province_model.dart';
import '../services/api_service.dart';

class FoodProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<FoodModel> _allFoods = [];
  List<FoodModel> _foods = [];
  List<FoodModel> _featuredFoods = [];
  List<FoodModel> _khmerFoods = [];
  List<CategoryModel> _categories = [];
  List<ProvinceModel> _provinces = [];

  bool _isLoading = false;
  String? _errorMessage;

  // Selected filters
  int? _selectedCategoryId;
  int? _selectedProvinceId;
  bool? _selectedKhmerFilter;
  String? _selectedIngredient;
  String _selectedSortBy = 'popular';
  String _searchQuery = '';

  FoodProvider(this._apiService) {
    loadInitialData();
  }

  List<FoodModel> get allFoods => _allFoods.isNotEmpty ? _allFoods : _foods;
  List<FoodModel> get foods => _foods;
  List<FoodModel> get featuredFoods => _featuredFoods;
  List<FoodModel> get khmerFoods => _khmerFoods;
  List<FoodModel> get recentFoods => allFoods.reversed.take(6).toList();
  List<FoodModel> get popularFoods {
    final sorted = List<FoodModel>.from(allFoods)
      ..sort((a, b) => b.viewCount.compareTo(a.viewCount));
    return sorted.take(6).toList();
  }
  List<CategoryModel> get categories => _categories;
  List<ProvinceModel> get provinces => _provinces;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int? get selectedCategoryId => _selectedCategoryId;
  int? get selectedProvinceId => _selectedProvinceId;
  bool? get selectedKhmerFilter => _selectedKhmerFilter;
  String? get selectedIngredient => _selectedIngredient;
  String get selectedSortBy => _selectedSortBy;
  String get searchQuery => _searchQuery;

  Future<void> loadInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _apiService.getFoods(),
        _apiService.getCategories(),
        _apiService.getProvinces(),
      ]);

      _foods = results[0] as List<FoodModel>;
      _allFoods = List<FoodModel>.from(_foods);
      _categories = results[1] as List<CategoryModel>;
      _provinces = results[2] as List<ProvinceModel>;

      _featuredFoods = _allFoods.where((f) => f.isFeatured).toList()
        ..sort((a, b) => b.recognitionCount.compareTo(a.recognitionCount));
      _khmerFoods = _allFoods.where((f) => f.isKhmerSpecialty).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
  }

  void setCategoryFilter(int? catId) {
    _selectedCategoryId = catId;
    _applyFilters();
  }

  void setProvinceFilter(int? provId) {
    _selectedProvinceId = provId;
    _applyFilters();
  }

  void setKhmerFilter(bool? isKhmer) {
    _selectedKhmerFilter = isKhmer;
    _applyFilters();
  }

  void setIngredientFilter(String? ingredient) {
    _selectedIngredient = ingredient;
    _applyFilters();
  }

  void setSortBy(String sortBy) {
    _selectedSortBy = sortBy;
    _applyFilters();
  }

  void resetFilters() {
    _selectedCategoryId = null;
    _selectedProvinceId = null;
    _selectedKhmerFilter = null;
    _selectedIngredient = null;
    _selectedSortBy = 'popular';
    _searchQuery = '';
    _applyFilters();
  }

  /// Applies a clean filter preset without carrying over stale category/province filters.
  void applyPresetFilter({
    int? categoryId,
    int? provinceId,
    bool? isKhmer,
    String sortBy = 'popular',
  }) {
    _selectedCategoryId = categoryId;
    _selectedProvinceId = provinceId;
    _selectedKhmerFilter = isKhmer;
    _selectedIngredient = null;
    _selectedSortBy = sortBy;
    _searchQuery = '';
    _applyFilters();
  }

  Future<void> _applyFilters() async {
    _isLoading = true;
    notifyListeners();

    _foods = await _apiService.getFoods(
      search: _searchQuery.isEmpty ? null : _searchQuery,
      categoryId: _selectedCategoryId,
      provinceId: _selectedProvinceId,
      isKhmerSpecialty: _selectedKhmerFilter,
      sortBy: _selectedSortBy,
    );

    if (_selectedIngredient != null && _selectedIngredient!.isNotEmpty) {
      final term = _selectedIngredient!.toLowerCase();
      _foods = _foods.where((f) =>
        f.description.toLowerCase().contains(term) ||
        f.shortDescription.toLowerCase().contains(term) ||
        (f.flavorProfile != null && f.flavorProfile!.toLowerCase().contains(term))
      ).toList();
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Filters the already-loaded full catalog in memory with zero extra network latency.
  List<FoodModel> filterLocalFoods({
    String query = '',
    int? categoryId,
    int? provinceId,
    bool? isKhmer,
    String sortBy = 'popular',
  }) {
    final q = query.trim().toLowerCase();
    final filtered = allFoods.where((f) {
      if (q.isNotEmpty) {
        final match = f.name.toLowerCase().contains(q) ||
            (f.khmerName != null && f.khmerName!.toLowerCase().contains(q)) ||
            f.shortDescription.toLowerCase().contains(q) ||
            (f.provinceName != null && f.provinceName!.toLowerCase().contains(q)) ||
            (f.categoryName != null && f.categoryName!.toLowerCase().contains(q)) ||
            (f.flavorProfile != null && f.flavorProfile!.toLowerCase().contains(q));
        if (!match) return false;
      }
      if (categoryId != null) {
        if (categoryId == 3) {
          if (!f.isKhmerSpecialty && f.categoryId != 3) return false;
        } else if (f.categoryId != categoryId) {
          return false;
        }
      }
      if (provinceId != null && f.provinceId != provinceId) return false;
      if (isKhmer != null && f.isKhmerSpecialty != isKhmer) return false;
      return true;
    }).toList();

    if (sortBy == 'name_asc') {
      filtered.sort((a, b) => a.name.compareTo(b.name));
    } else if (sortBy == 'new') {
      filtered.sort((a, b) => b.id.compareTo(a.id));
    } else {
      filtered.sort((a, b) => b.viewCount.compareTo(a.viewCount));
    }
    return filtered;
  }

  Future<FoodModel?> getFoodDetail(int id) async {
    try {
      return await _apiService.getFoodDetail(id);
    } catch (_) {
      return _foods.firstWhere((f) => f.id == id, orElse: () => _foods.first);
    }
  }
}
