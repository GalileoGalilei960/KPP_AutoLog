import '../../core/services/crashlytics_service.dart';
import '../../core/services/firestore_rest_client.dart';
import '../models/service_reminder.dart';
import 'reminders_repository.dart';

/// Репозиторій сервісних нагадувань із синхронізацією у Cloud Firestore
/// та локальним кешуванням у [LocalRemindersRepository] як fallback.
class FirestoreRemindersRepository implements RemindersRepository {
  final FirestoreRestClient _client;
  final LocalRemindersRepository _localFallback;

  FirestoreRemindersRepository({
    required FirestoreRestClient client,
    LocalRemindersRepository? localFallback,
  })  : _client = client,
        _localFallback = localFallback ?? LocalRemindersRepository();

  String? get _uid => _client.currentUid;

  String _collectionPath(String uid) => 'users/$uid/reminders';

  @override
  Future<List<ServiceReminder>> getReminders({String? vehicleId}) async {
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final docs = await _client.getCollection(_collectionPath(uid));
        List<ServiceReminder> reminders;
        if (docs.isNotEmpty) {
          reminders = docs.map(ServiceReminder.fromJson).toList();
        } else {
          reminders = await _localFallback.getReminders();
          for (final r in reminders) {
            await _client.setDocument(
              '${_collectionPath(uid)}/${r.id}',
              r.toJson(),
            );
          }
        }
        if (vehicleId != null && vehicleId.isNotEmpty) {
          return reminders.where((r) => r.vehicleId == vehicleId).toList();
        }
        return reminders;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreRemindersRepository.getReminders failed, using local fallback',
        );
      }
    }
    return _localFallback.getReminders(vehicleId: vehicleId);
  }

  @override
  Future<ServiceReminder> addReminder(ServiceReminder reminder) async {
    final savedLocal = await _localFallback.addReminder(reminder);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.setDocument(
          '${_collectionPath(uid)}/${savedLocal.id}',
          savedLocal.toJson(),
        );
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreRemindersRepository.addReminder failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<ServiceReminder> updateReminder(ServiceReminder reminder) async {
    final savedLocal = await _localFallback.updateReminder(reminder);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.setDocument(
          '${_collectionPath(uid)}/${savedLocal.id}',
          savedLocal.toJson(),
        );
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreRemindersRepository.updateReminder failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<void> deleteReminder(String id) async {
    await _localFallback.deleteReminder(id);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.deleteDocument('${_collectionPath(uid)}/$id');
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreRemindersRepository.deleteReminder failed',
        );
      }
    }
  }
}
