import 'package:dio/dio.dart';

import '../api_config.dart';
import '../models/user_model.dart';
import '../storage/token_storage.dart';

class ApiClient {
  late final Dio dio;

  final TokenStorage _tokenStorage = TokenStorage();

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final isLoginRequest =
              options.path == ApiConfig.identityLogin;

          if (!isLoginRequest) {
            final token = await _tokenStorage.getToken();

            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] =
                  'Bearer $token';
            }
          }

          handler.next(options);
        },
      ),
    );
  }

  Future<Response<dynamic>> login({
    required String login,
    required String password,
  }) async {
    final response = await dio.post(
      ApiConfig.identityLogin,
      data: {
        'email': login,
        'password': password,
      },
    );

    final data = response.data;

    if (data is Map<String, dynamic> &&
        data['success'] == true &&
        data['token'] is String &&
        (data['token'] as String).isNotEmpty) {
      await _tokenStorage.saveToken(
        data['token'] as String,
      );
    }

    return response;
  }

  Future<Response<dynamic>> me() async {
    return dio.get(
      ApiConfig.me,
    );
  }

  Future<UserModel> getMe() async {
    final response = await me();

    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw Exception('Response /me tidak valid.');
    }

    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ??
            'Gagal mengambil data user.',
      );
    }

    final user = data['user'];

    if (user is! Map<String, dynamic>) {
      throw Exception(
        'Data user dari /me tidak valid.',
      );
    }

    return UserModel.fromJson(user);
  }
}

