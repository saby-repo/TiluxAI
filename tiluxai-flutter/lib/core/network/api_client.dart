import 'package:dio/dio.dart';
import '../constants/app_constants.dart';

class AppError {
  final String message;
  final String? code;
  final int? statusCode;

  const AppError({required this.message, this.code, this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio _dio;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(_ErrorInterceptor());
    _dio.interceptors.add(LogInterceptor(
      requestBody: false,
      responseBody: false,
      error: true,
    ));
  }

  Dio get dio => _dio;
}

class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    String message = 'An unexpected error occurred';
    String? code;

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      message = 'Connection timed out. Please check your network.';
      code = 'TIMEOUT';
    } else if (err.type == DioExceptionType.connectionError) {
      message = 'Unable to connect to the server. Please check your network.';
      code = 'NETWORK_ERROR';
    } else if (err.response != null) {
      final detail = err.response?.data;
      if (detail is Map<String, dynamic>) {
        message = detail['error'] as String? ?? message;
        code = detail['error_code'] as String?;
      }
    }

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: AppError(message: message, code: code, statusCode: statusCode),
      ),
    );
  }
}

AppError extractError(Object error) {
  if (error is DioException && error.error is AppError) {
    return error.error as AppError;
  }
  return AppError(message: error.toString());
}
