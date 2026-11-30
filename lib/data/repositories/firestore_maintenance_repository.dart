import '../../core/services/crashlytics_service.dart';
import '../../core/services/firestore_rest_client.dart';
import '../models/maintenance_record.dart';
import 'maintenance_repository.dart';

/// Репозиторій записів обслуговування із синхронізацією у Cloud Firestore
/// та локальним кешуванням у [LocalMaintenanceRepository] як fallback.
class FirestoreMaintenanceRepository implements MaintenanceRepository {
  final FirestoreRestClient _client;
  final LocalMaintenanceRepository _localFallback;

  FirestoreMaintenanceRepository({
    required FirestoreRestClient client,
    LocalMaintenanceRepository? localFallback,
  })  : _client = client,
        _localFallback = localFallback ?? LocalMaintenanceRepository();

  String? get _uid => _client.currentUid;

  String _collectionPath(String uid) => 'users/$uid/maintenance_records';

  @override
  Future<List<MaintenanceRecord>> getRecords({String? vehicleId}) async {
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final docs = await _client.getCollection(_collectionPath(uid));
        List<MaintenanceRecord> records;
        if (docs.isNotEmpty) {
          records = docs.map(MaintenanceRecord.fromJson).toList();
          records.sort((a, b) => b.serviceDate.compareTo(a.serviceDate));
        } else {
          // Перша ініціалізація: переносимо стартові локальні записи у Firestore
          records = await _localFallback.getRecords();
          for (final rec in records) {
            await _client.setDocument(
              '${_collectionPath(uid)}/${rec.id}',
              rec.toJson(),
            );
          }
        }
        if (vehicleId != null && vehicleId.isNotEmpty) {
          return records.where((r) => r.vehicleId == vehicleId).toList();
        }
        return records;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreMaintenanceRepository.getRecords failed, using local fallback',
        );
      }
    }
    return _localFallback.getRecords(vehicleId: vehicleId);
  }

  @override
  Future<MaintenanceRecord> addRecord(MaintenanceRecord record) async {
    final savedLocal = await _localFallback.addRecord(record);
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
          reason: 'FirestoreMaintenanceRepository.addRecord failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<MaintenanceRecord> updateRecord(MaintenanceRecord record) async {
    final savedLocal = await _localFallback.updateRecord(record);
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
          reason: 'FirestoreMaintenanceRepository.updateRecord failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<void> deleteRecord(String id) async {
    await _localFallback.deleteRecord(id);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.deleteDocument('${_collectionPath(uid)}/$id');
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreMaintenanceRepository.deleteRecord failed',
        );
      }
    }
  }
}
