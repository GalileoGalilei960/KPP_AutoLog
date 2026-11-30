import 'package:dio/dio.dart';

import '../../data/repositories/auth_repository.dart';
import '../config/firebase_config.dart';

/// HTTP-клієнт на базі [Dio] для роботи з Cloud Firestore REST API v1.
///
/// Використовується замість нативного `cloud_firestore` для повної підтримки
/// Linux Desktop та кросплатформної сумісності.
class FirestoreRestClient {
  final Dio _dio;
  final AuthRepository _authRepository;

  FirestoreRestClient({
    required AuthRepository authRepository,
    Dio? dio,
  })  : _authRepository = authRepository,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl:
                    'https://firestore.googleapis.com/v1/projects/${FirebaseConfig.projectId}/databases/(default)/documents',
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: {'Content-Type': 'application/json'},
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _authRepository.currentUser?.idToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  /// Чи доступний хмарний запит (користувач має дійсний Firebase ID Token)
  bool get canSync {
    final user = _authRepository.currentUser;
    return FirebaseConfig.isConfigured &&
        user != null &&
        user.idToken != null &&
        user.idToken!.isNotEmpty &&
        !user.idToken!.startsWith('mock_');
  }

  String? get currentUid => _authRepository.currentUser?.uid;

  /// Отримати всі документи з колекції [collectionPath]
  Future<List<Map<String, dynamic>>> getCollection(String collectionPath) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/$collectionPath',
      queryParameters: {'pageSize': 200},
    );
    final data = response.data;
    if (data == null || data['documents'] == null) {
      return [];
    }
    final docs = data['documents'] as List<dynamic>;
    return docs.map((doc) {
      final map = doc as Map<String, dynamic>;
      final name = map['name'] as String? ?? '';
      final docId = name.split('/').last;
      final fields = map['fields'] as Map<String, dynamic>? ?? {};
      final decoded = _decodeFields(fields);
      decoded['id'] ??= docId;
      return decoded;
    }).toList();
  }

  /// Отримати один документ за шляхом [documentPath]
  Future<Map<String, dynamic>?> getDocument(String documentPath) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/$documentPath');
      final data = response.data;
      if (data == null || data['fields'] == null) return null;
      final fields = data['fields'] as Map<String, dynamic>;
      return _decodeFields(fields);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Створити або оновити документ за шляхом [documentPath]
  Future<void> setDocument(
    String documentPath,
    Map<String, dynamic> data,
  ) async {
    await _dio.patch<Map<String, dynamic>>(
      '/$documentPath',
      data: {'fields': _encodeFields(data)},
    );
  }

  /// Видалити документ за шляхом [documentPath]
  Future<void> deleteDocument(String documentPath) async {
    try {
      await _dio.delete<void>('/$documentPath');
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return;
      rethrow;
    }
  }

  // --- Конвертація між Dart Map та Firestore REST Value format ---

  static Map<String, dynamic> _encodeFields(Map<String, dynamic> map) {
    final result = <String, dynamic>{};
    map.forEach((key, value) {
      result[key] = _encodeValue(value);
    });
    return result;
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) {
      return {'nullValue': null};
    } else if (value is bool) {
      return {'booleanValue': value};
    } else if (value is int) {
      return {'integerValue': value.toString()};
    } else if (value is double) {
      return {'doubleValue': value};
    } else if (value is String) {
      return {'stringValue': value};
    } else if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(_encodeValue).toList(),
        },
      };
    } else if (value is Map<String, dynamic>) {
      return {
        'mapValue': {'fields': _encodeFields(value)},
      };
    }
    return {'stringValue': value.toString()};
  }

  static Map<String, dynamic> _decodeFields(Map<String, dynamic> fields) {
    final result = <String, dynamic>{};
    fields.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        result[key] = _decodeValue(value);
      }
    });
    return result;
  }

  static dynamic _decodeValue(Map<String, dynamic> value) {
    if (value.containsKey('nullValue')) return null;
    if (value.containsKey('booleanValue')) return value['booleanValue'] as bool;
    if (value.containsKey('integerValue')) {
      return int.tryParse(value['integerValue'].toString()) ?? 0;
    }
    if (value.containsKey('doubleValue')) {
      return (value['doubleValue'] as num).toDouble();
    }
    if (value.containsKey('stringValue')) return value['stringValue'] as String;
    if (value.containsKey('timestampValue')) {
      return value['timestampValue'] as String;
    }
    if (value.containsKey('arrayValue')) {
      final arr = value['arrayValue'] as Map<String, dynamic>;
      final values = arr['values'] as List<dynamic>? ?? [];
      return values
          .map((e) => _decodeValue(e as Map<String, dynamic>))
          .toList();
    }
    if (value.containsKey('mapValue')) {
      final mapVal = value['mapValue'] as Map<String, dynamic>;
      final fields = mapVal['fields'] as Map<String, dynamic>? ?? {};
      return _decodeFields(fields);
    }
    return null;
  }
}
