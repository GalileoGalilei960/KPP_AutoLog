import '../../core/services/crashlytics_service.dart';
import '../../core/services/firestore_rest_client.dart';
import '../models/user_settings.dart';
import 'settings_repository.dart';

/// Репозиторій налаштувань користувача із синхронізацією у Cloud Firestore
/// та локальним кешуванням у [LocalSettingsRepository] як fallback.
class FirestoreSettingsRepository implements SettingsRepository {
  final FirestoreRestClient _client;
  final LocalSettingsRepository _localFallback;

  FirestoreSettingsRepository({
    required FirestoreRestClient client,
    LocalSettingsRepository? localFallback,
  })  : _client = client,
        _localFallback = localFallback ?? LocalSettingsRepository();

  String? get _uid => _client.currentUid;

  String _documentPath(String uid) => 'users/$uid/settings/preferences';

  @override
  Future<UserSettings> getSettings() async {
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final doc = await _client.getDocument(_documentPath(uid));
        if (doc != null) {
          final settings = UserSettings.fromJson(doc);
          await _localFallback.saveSettings(settings);
          return settings;
        }
        final local = await _localFallback.getSettings();
        await _client.setDocument(_documentPath(uid), local.toJson());
        return local;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreSettingsRepository.getSettings failed, using local fallback',
        );
      }
    }
    return _localFallback.getSettings();
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    await _localFallback.saveSettings(settings);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.setDocument(_documentPath(uid), settings.toJson());
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreSettingsRepository.saveSettings failed',
        );
      }
    }
  }
}
