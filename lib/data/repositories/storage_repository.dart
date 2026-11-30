import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../core/config/supabase_config.dart';
import '../../core/services/crashlytics_service.dart';

/// Результат завантаження файлу у хмарне сховище
class UploadedFileResult {
  final String url;
  final String fileName;
  final bool isCloudUrl;

  const UploadedFileResult({
    required this.url,
    required this.fileName,
    required this.isCloudUrl,
  });
}

/// Абстрактний репозиторій для роботи з файлами та медіа у хмарному сховищі
abstract class StorageRepository {
  Future<UploadedFileResult> uploadFile({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  });

  Future<UploadedFileResult> uploadLocalFile({
    required String folder,
    required File file,
  });

  Future<void> deleteFile(String publicUrl);
}

/// Реалізація [StorageRepository] на базі Supabase Storage REST API та [Dio].
///
/// Якщо Supabase ще не налаштований у `secrets.json`, зберігає файл локально
/// як fallback, щоб інтерфейс залишався працездатним.
class SupabaseStorageRepository implements StorageRepository {
  final Dio _dio;

  SupabaseStorageRepository({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  @override
  Future<UploadedFileResult> uploadLocalFile({
    required String folder,
    required File file,
  }) async {
    final bytes = await file.readAsBytes();
    final fileName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'file_${DateTime.now().millisecondsSinceEpoch}';

    return uploadFile(
      folder: folder,
      fileName: fileName,
      bytes: bytes,
      contentType: _guessContentType(fileName),
    );
  }

  @override
  Future<UploadedFileResult> uploadFile({
    required String folder,
    required String fileName,
    required Uint8List bytes,
    String? contentType,
  }) async {
    final sanitizedName = _sanitizeFileName(fileName);
    final uniqueName =
        '${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';
    final objectPath = '$folder/$uniqueName';

    if (SupabaseConfig.isConfigured) {
      final baseUrl = SupabaseConfig.url.endsWith('/')
          ? SupabaseConfig.url.substring(0, SupabaseConfig.url.length - 1)
          : SupabaseConfig.url;
      final bucket = SupabaseConfig.bucket;
      final uploadUrl = '$baseUrl/storage/v1/object/$bucket/$objectPath';

      try {
        await _dio.post<dynamic>(
          uploadUrl,
          data: Stream.fromIterable([bytes]),
          options: Options(
            headers: {
              'apikey': SupabaseConfig.anonKey,
              'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
              'Content-Type': contentType ?? _guessContentType(fileName),
              'Content-Length': bytes.length,
              'x-upsert': 'true',
            },
          ),
        );

        final publicUrl =
            '$baseUrl/storage/v1/object/public/$bucket/$objectPath';
        return UploadedFileResult(
          url: publicUrl,
          fileName: sanitizedName,
          isCloudUrl: true,
        );
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'SupabaseStorageRepository.uploadFile failed',
        );
        rethrow;
      }
    }

    // Fallback: локальне збереження у тимчасову директорію, якщо ключі Supabase не задані
    final tempDir = Directory('${Directory.systemTemp.path}/autoservice_media/$folder');
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    final localFile = File('${tempDir.path}/$uniqueName');
    await localFile.writeAsBytes(bytes);

    return UploadedFileResult(
      url: localFile.path,
      fileName: sanitizedName,
      isCloudUrl: false,
    );
  }

  @override
  Future<void> deleteFile(String publicUrl) async {
    if (!SupabaseConfig.isConfigured) return;

    final baseUrl = SupabaseConfig.url.endsWith('/')
        ? SupabaseConfig.url.substring(0, SupabaseConfig.url.length - 1)
        : SupabaseConfig.url;
    final prefix = '$baseUrl/storage/v1/object/public/${SupabaseConfig.bucket}/';
    if (!publicUrl.startsWith(prefix)) return;

    final objectPath = publicUrl.substring(prefix.length);
    final deleteUrl =
        '$baseUrl/storage/v1/object/${SupabaseConfig.bucket}/$objectPath';

    try {
      await _dio.delete<void>(
        deleteUrl,
        options: Options(
          headers: {
            'apikey': SupabaseConfig.anonKey,
            'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
          },
        ),
      );
    } catch (e, stack) {
      CrashlyticsService.instance.recordError(
        e,
        stack,
        reason: 'SupabaseStorageRepository.deleteFile failed',
      );
    }
  }

  static String _sanitizeFileName(String name) {
    return name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  static String _guessContentType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    } else if (lower.endsWith('.png')) {
      return 'image/png';
    } else if (lower.endsWith('.webp')) {
      return 'image/webp';
    } else if (lower.endsWith('.pdf')) {
      return 'application/pdf';
    }
    return 'application/octet-stream';
  }
}
