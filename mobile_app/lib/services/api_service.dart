import 'dart:io';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_constants.dart';
import '../models/user_model.dart';
import '../models/food_model.dart';
import '../models/category_model.dart';
import '../models/province_model.dart';
import '../models/recognition_result_model.dart';

class ApiService {
  late final Dio _dio;
  String? _authToken;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Accept': 'application/json',
      },
    ));

    // Request interceptor to attach JWT token
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (_authToken != null) {
          options.headers['Authorization'] = 'Bearer $_authToken';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) {
        return handler.next(error);
      },
    ));

    _loadTokenFromStorage();
  }

  Future<void> _loadTokenFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString('auth_token');
    } catch (_) {}
  }

  void setToken(String? token) {
    _authToken = token;
  }

  // ================= AUTHENTICATION =================
  Future<UserModel> login(String email, String password) async {
    try {
      final res = await _dio.post(ApiConstants.login, data: {
        'email': email,
        'password': password,
      });
      final data = res.data;
      final token = data['access_token'];
      _authToken = token;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      return UserModel.fromJson(data, token: token);
    } catch (e) {
      throw _handleError(e, 'Đăng nhập không thành công');
    }
  }

  Future<UserModel> register(String fullName, String email, String password, {String? phone}) async {
    try {
      final res = await _dio.post(ApiConstants.register, data: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'phone': phone,
      });
      final data = res.data;
      final token = data['access_token'];
      _authToken = token;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      return UserModel.fromJson(data, token: token);
    } catch (e) {
      throw _handleError(e, 'Đăng ký tài khoản không thành công');
    }
  }

  Future<String> forgotPassword(String email) async {
    try {
      final res = await _dio.post(ApiConstants.forgotPassword, data: {'email': email});
      return res.data['message'] ?? 'Yêu cầu khôi phục mật khẩu đã được gửi.';
    } catch (e) {
      throw _handleError(e, 'Lỗi gửi yêu cầu khôi phục mật khẩu');
    }
  }

  Future<UserModel> getProfile() async {
    try {
      final res = await _dio.get(ApiConstants.userProfile);
      return UserModel.fromJson(res.data, token: _authToken);
    } catch (e) {
      throw _handleError(e, 'Không thể tải thông tin cá nhân');
    }
  }

  // ================= FOODS =================
  Future<List<FoodModel>> getFoods({
    String? search,
    int? categoryId,
    int? provinceId,
    bool? isKhmerSpecialty,
    bool? isFeatured,
    String? sortBy,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (search != null && search.isNotEmpty) queryParams['search'] = search;
      if (categoryId != null) queryParams['category_id'] = categoryId;
      if (provinceId != null) queryParams['province_id'] = provinceId;
      if (isKhmerSpecialty != null) queryParams['is_khmer_specialty'] = isKhmerSpecialty;
      if (isFeatured != null) queryParams['is_featured'] = isFeatured;
      if (sortBy != null) queryParams['sort_by'] = sortBy;

      final res = await _dio.get(ApiConstants.foods, queryParameters: queryParams);
      return (res.data as List).map((json) => FoodModel.fromJson(json)).toList();
    } catch (e) {
      return _getOfflineFallbackFoods(search: search, isKhmer: isKhmerSpecialty);
    }
  }

  Future<FoodModel> getFoodDetail(int id) async {
    try {
      final res = await _dio.get('${ApiConstants.foods}/$id');
      return FoodModel.fromJson(res.data);
    } catch (e) {
      throw _handleError(e, 'Không thể tải thông tin món ăn');
    }
  }

  Future<List<FoodModel>> getRelatedFoods(int id) async {
    try {
      final res = await _dio.get('${ApiConstants.foods}/$id/related');
      return (res.data as List).map((json) => FoodModel.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  // ================= CATEGORIES & PROVINCES =================
  Future<List<CategoryModel>> getCategories() async {
    try {
      final res = await _dio.get(ApiConstants.categories);
      return (res.data as List).map((json) => CategoryModel.fromJson(json)).toList();
    } catch (e) {
      return _getFallbackCategories();
    }
  }

  Future<List<ProvinceModel>> getProvinces() async {
    try {
      final res = await _dio.get(ApiConstants.provinces);
      return (res.data as List).map((json) => ProvinceModel.fromJson(json)).toList();
    } catch (e) {
      return _getFallbackProvinces();
    }
  }

  // ================= AI RECOGNITION =================
  Future<RecognitionResultModel> predictFoodImage(String imagePath) async {
    try {
      final filename = imagePath.split(Platform.pathSeparator).last;
      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(imagePath, filename: filename),
      });

      final res = await _dio.post(ApiConstants.predict, data: formData);
      return RecognitionResultModel.fromJson(res.data);
    } catch (e) {
      throw _handleError(e, 'Không thể kết nối dịch vụ nhận dạng AI');
    }
  }

  Future<List<Map<String, dynamic>>> getRecognitionHistory() async {
    try {
      final res = await _dio.get(ApiConstants.history);
      return List<Map<String, dynamic>>.from(res.data);
    } catch (e) {
      return [];
    }
  }

  Future<RecognitionResultModel?> getRecognitionDetail(int id) async {
    try {
      final res = await _dio.get('/recognition/$id');
      return RecognitionResultModel.fromJson(res.data);
    } catch (_) {
      return null;
    }
  }

  // ================= FAVORITES =================
  Future<List<FoodModel>> getFavorites() async {
    try {
      final res = await _dio.get(ApiConstants.favorites);
      return (res.data as List).map((json) => FoodModel.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> toggleFavorite(int foodId) async {
    try {
      final res = await _dio.post('${ApiConstants.favorites}/$foodId');
      return res.data['is_favorite'] ?? true;
    } catch (e) {
      return false;
    }
  }

  Future<UserModel> updateProfile({String? fullName, String? phone, String? avatarUrl}) async {
    try {
      final res = await _dio.put(ApiConstants.userProfile, data: {
        if (fullName != null) 'full_name': fullName,
        if (phone != null) 'phone': phone,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      });
      return UserModel.fromJson(res.data, token: _authToken);
    } catch (e) {
      throw _handleError(e, 'Không thể cập nhật hồ sơ');
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    try {
      await _dio.put(ApiConstants.changePassword, data: {
        'current_password': currentPassword,
        'new_password': newPassword,
      });
    } catch (e) {
      throw _handleError(e, 'Đổi mật khẩu không thành công');
    }
  }

  Future<bool> deleteRecognitionHistoryItem(int id) async {
    try {
      await _dio.delete('${ApiConstants.history}/$id');
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearRecognitionHistory() async {
    try {
      await _dio.delete(ApiConstants.history);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final res = await _dio.get(ApiConstants.notifications);
      return List<Map<String, dynamic>>.from(res.data);
    } catch (e) {
      return [
        {
          'id': 1,
          'title': 'Chào mừng bạn đến với Mekong Food AI!',
          'message': 'Ứng dụng nhận diện và khám phá văn hóa ẩm thực Đồng bằng sông Cửu Long & Khmer Nam Bộ.',
          'type': 'WELCOME',
          'is_read': false,
          'created_at': DateTime.now().toIso8601String(),
        },
        {
          'id': 2,
          'title': 'Tính năng mới: AI Nhận Dạng 25 Món Đặc Sản',
          'message': 'Chụp ảnh món ăn ngay hôm nay để trải nghiệm mô hình MobileNetV3 với độ chính xác cao.',
          'type': 'FEATURE',
          'is_read': false,
          'created_at': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
        },
        {
          'id': 3,
          'title': 'Khám phá đặc sản Khmer Nam Bộ',
          'message': 'Khám phá hương vị cốm dẹp Ombok, bún nước lèo và bánh cống Sóc Trăng trứ danh.',
          'type': 'DISCOVERY',
          'is_read': true,
          'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        }
      ];
    }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await _dio.put('${ApiConstants.notifications}/$id/read');
    } catch (_) {}
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await _dio.put('${ApiConstants.notifications}/read-all');
    } catch (_) {}
  }

  Future<void> deleteNotification(int id) async {
    try {
      await _dio.delete('${ApiConstants.notifications}/$id');
    } catch (_) {}
  }

  Future<bool> sendFeedback(String comment, {int? rating, String? contactEmail}) async {
    try {
      await _dio.post(ApiConstants.feedbacks, data: {
        'comment': comment,
        if (rating != null) 'rating': rating,
        if (contactEmail != null) 'contact_email': contactEmail,
      });
      return true;
    } catch (e) {
      throw _handleError(e, 'Gửi phản hồi thất bại');
    }
  }

  // Error Helper
  String _handleError(dynamic error, String defaultMsg) {
    if (error is DioException) {
      if (error.response?.data != null && error.response?.data is Map) {
        return error.response?.data['detail'] ?? defaultMsg;
      }
      if (error.type == DioExceptionType.connectionTimeout || error.type == DioExceptionType.connectionError) {
        return 'Không thể kết nối đến máy chủ Backend ($defaultMsg). Vui lòng kiểm tra mạng.';
      }
    }
    return defaultMsg;
  }

  // ================= OFFLINE FALLBACK ASSETS =================
  List<FoodModel> _getOfflineFallbackFoods({String? search, bool? isKhmer}) {
    final list = [
      FoodModel(
        id: 1,
        name: 'Bánh Cống Sóc Trăng',
        khmerName: 'Nhum Cong',
        slug: 'banh-cong-soc-trang',
        aiClassLabel: 'banh_cong',
        shortDescription: 'Bánh chiên giòn rụm với đậu xanh, thịt băm và tôm tươi nguyên con.',
        description: 'Bánh cống là đặc sản nức tiếng của đồng bào Khmer và người Hoa tại Sóc Trăng...',
        isKhmerSpecialty: true,
        isFeatured: true,
        categoryName: 'Bánh Dân Gian',
        provinceName: 'Sóc Trăng',
        priceRange: '15.000 - 30.000 VNĐ',
      ),
      FoodModel(
        id: 2,
        name: 'Bún Nước Lèo Sóc Trăng',
        khmerName: 'Num Banh Chok',
        slug: 'bun-nuoc-leo-soc-trang',
        aiClassLabel: 'bun_nuoc_leo',
        shortDescription: 'Món bún trứ danh với nước lèo nấu từ mắm bò hóc (prohok) và ngải bún.',
        description: 'Bún nước lèo là linh hồn ẩm thực miền Tây Nam Bộ...',
        isKhmerSpecialty: true,
        isFeatured: true,
        categoryName: 'Món Bún & Nước Dùng',
        provinceName: 'Sóc Trăng',
        priceRange: '30.000 - 50.000 VNĐ',
      ),
      FoodModel(
        id: 3,
        name: 'Bánh Pía Sóc Trăng',
        khmerName: 'Banh Pia',
        slug: 'banh-pia-soc-trang',
        aiClassLabel: 'banh_pia',
        shortDescription: 'Bánh ngọt ngàn lớp vỏ mỏng tang bao bọc nhân sầu riêng, đậu xanh và trứng muối.',
        isKhmerSpecialty: false,
        isFeatured: true,
        categoryName: 'Chè & Món Tráng Miệng',
        provinceName: 'Sóc Trăng',
        priceRange: '60.000 - 120.000 VNĐ',
      ),
      FoodModel(
        id: 5,
        name: 'Lẩu Mắm Cần Thơ',
        slug: 'lau-mam-can-tho',
        aiClassLabel: 'lau_mam',
        shortDescription: 'Nồi lẩu thơm nức quy tụ hàng chục loại rau đồng nội và cá sông tươi ngon.',
        isKhmerSpecialty: false,
        isFeatured: true,
        categoryName: 'Món Lẩu & Canh Đồng',
        provinceName: 'Cần Thơ',
        priceRange: '180.000 - 350.000 VNĐ',
      ),
      FoodModel(
        id: 7,
        name: 'Bánh Tét Trà Cuôn Trà Vinh',
        khmerName: 'Num Tet Tra Cuon',
        slug: 'banh-tet-tra-cuon-tra-vinh',
        aiClassLabel: 'banh_tet_tra_cuon',
        shortDescription: 'Đòn bánh tét trứ danh màu xanh lá ngót, nếp dẻo thơm nhân trứng muối và thịt mỡ.',
        isKhmerSpecialty: true,
        isFeatured: true,
        categoryName: 'Bánh Dân Gian',
        provinceName: 'Trà Vinh',
        priceRange: '80.000 - 140.000 VNĐ',
      ),
      FoodModel(
        id: 13,
        name: 'Cốm Dẹp Khmer (Om Bok)',
        khmerName: 'Om Bok',
        slug: 'com-dep-khmer-om-bok',
        aiClassLabel: 'com_dep_khmer',
        shortDescription: 'Lúa nếp non giã dẹp trộn dừa nạo và đường thốt nốt thơm lừng ngày hội Ok Om Bok.',
        isKhmerSpecialty: true,
        isFeatured: true,
        categoryName: 'Đặc Sản Khmer Nam Bộ',
        provinceName: 'Trà Vinh',
        priceRange: '40.000 - 80.000 VNĐ',
      )
    ];

    if (isKhmer == true) {
      return list.where((f) => f.isKhmerSpecialty).toList();
    }
    return list;
  }

  List<CategoryModel> _getFallbackCategories() {
    return [
      CategoryModel(id: 1, name: 'Món Bún & Nước Dùng', slug: 'mon-bun-nuoc-dung', icon: 'soup_kitchen', foodsCount: 6),
      CategoryModel(id: 2, name: 'Bánh Dân Gian', slug: 'banh-dan-gian', icon: 'bakery_dining', foodsCount: 8),
      CategoryModel(id: 3, name: 'Đặc Sản Khmer Nam Bộ', slug: 'dac-san-khmer', icon: 'temple_buddhist', foodsCount: 7),
      CategoryModel(id: 4, name: 'Món Lẩu & Canh Đồng', slug: 'mon-lau-canh-dong', icon: 'ramen_dining', foodsCount: 4),
      CategoryModel(id: 5, name: 'Món Nướng & Dân Dã', slug: 'mon-nuong-dan-da', icon: 'outdoor_grill', foodsCount: 3),
      CategoryModel(id: 6, name: 'Chè & Món Tráng Miệng', slug: 'che-trang-mieng', icon: 'icecream', foodsCount: 4),
    ];
  }

  List<ProvinceModel> _getFallbackProvinces() {
    return [
      ProvinceModel(id: 1, name: 'Sóc Trăng', slug: 'soc-trang', region: 'ĐBSCL', specialtyOverview: 'Cái nôi văn hóa Khmer với bánh cống, bún nước lèo'),
      ProvinceModel(id: 2, name: 'Trà Vinh', slug: 'tra-vinh', region: 'ĐBSCL', specialtyOverview: 'Miền đất cổ thụ với bánh tét Trà Cuôn và cốm dẹp Om bok'),
      ProvinceModel(id: 3, name: 'An Giang', slug: 'an-giang', region: 'ĐBSCL', specialtyOverview: 'Xứ sở thốt nốt Bảy Núi và gỏi sầu đâu cá sặc'),
      ProvinceModel(id: 4, name: 'Cần Thơ', slug: 'can-tho', region: 'ĐBSCL', specialtyOverview: 'Tây Đô hoa lệ với lẩu mắm Ninh Kiều và vịt nấu chao'),
      ProvinceModel(id: 5, name: 'Đồng Tháp', slug: 'dong-thap', region: 'ĐBSCL', specialtyOverview: 'Đất sen hồng với hủ tiếu Sa Đéc và cá lóc nướng trui'),
    ];
  }
}
