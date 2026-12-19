import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../services/api_service.dart';

class FavoriteProvider extends ChangeNotifier {
  final ApiService _apiService;
  List<FoodModel> _favorites = [];
  bool _isLoading = false;

  FavoriteProvider(this._apiService) {
    loadFavorites();
  }

  List<FoodModel> get favorites => _favorites;
  bool get isLoading => _isLoading;

  bool isFavorite(int foodId) {
    return _favorites.any((f) => f.id == foodId);
  }

  Future<void> loadFavorites() async {
    _isLoading = true;
    notifyListeners();
    try {
      _favorites = await _apiService.getFavorites();
    } catch (_) {}
    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleFavorite(FoodModel food) async {
    final alreadyFav = isFavorite(food.id);
    if (alreadyFav) {
      _favorites.removeWhere((f) => f.id == food.id);
      food.isFavorite = false;
    } else {
      _favorites.add(food);
      food.isFavorite = true;
    }
    notifyListeners();

    try {
      await _apiService.toggleFavorite(food.id);
    } catch (_) {}
  }
}
