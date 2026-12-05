import '../../core/services/crashlytics_service.dart';
import '../../core/services/firestore_rest_client.dart';
import '../models/vehicle.dart';
import 'vehicles_repository.dart';

/// Репозиторій автомобілів із синхронізацією у Cloud Firestore (через REST API)
/// та локальним кешуванням у [LocalVehiclesRepository] як fallback.
class FirestoreVehiclesRepository implements VehiclesRepository {
  final FirestoreRestClient _client;
  final LocalVehiclesRepository _localFallback;

  FirestoreVehiclesRepository({
    required FirestoreRestClient client,
    LocalVehiclesRepository? localFallback,
  })  : _client = client,
        _localFallback = localFallback ?? LocalVehiclesRepository();

  String? get _uid => _client.currentUid;

  String _collectionPath(String uid) => 'users/$uid/vehicles';

  @override
  Future<List<Vehicle>> getVehicles() async {
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final docs = await _client.getCollection(_collectionPath(uid));
        if (docs.isNotEmpty) {
          final vehicles = docs
              .map(Vehicle.fromJson)
              .map(LocalVehiclesRepository.withDefaultPhoto)
              .toList();
          vehicles.sort((a, b) => (b.updatedAt ?? DateTime(2000))
              .compareTo(a.updatedAt ?? DateTime(2000)));
          return vehicles;
        }
        // Перша ініціалізація: переносимо початкові локальні авто в Firestore
        final local = await _localFallback.getVehicles();
        for (final v in local) {
          final withUid = v.copyWith(userId: uid);
          await _client.setDocument(
            '${_collectionPath(uid)}/${v.id}',
            withUid.toJson(),
          );
        }
        return local;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreVehiclesRepository.getVehicles failed, using local fallback',
        );
      }
    }
    return _localFallback.getVehicles();
  }

  @override
  Future<Vehicle> addVehicle(Vehicle vehicle) async {
    final savedLocal = await _localFallback.addVehicle(vehicle);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final withUid = savedLocal.copyWith(
          userId: uid,
          updatedAt: savedLocal.updatedAt ?? DateTime.now(),
        );
        await _client.setDocument(
          '${_collectionPath(uid)}/${withUid.id}',
          withUid.toJson(),
        );
        return withUid;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreVehiclesRepository.addVehicle failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final savedLocal = await _localFallback.updateVehicle(vehicle);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final withUid = savedLocal.copyWith(
          userId: uid,
          updatedAt: DateTime.now(),
        );
        await _client.setDocument(
          '${_collectionPath(uid)}/${withUid.id}',
          withUid.toJson(),
        );
        return withUid;
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreVehiclesRepository.updateVehicle failed',
        );
      }
    }
    return savedLocal;
  }

  @override
  Future<void> deleteVehicle(String id) async {
    await _localFallback.deleteVehicle(id);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        await _client.deleteDocument('${_collectionPath(uid)}/$id');
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreVehiclesRepository.deleteVehicle failed',
        );
      }
    }
  }

  @override
  Future<void> setActiveVehicle(String id) async {
    await _localFallback.setActiveVehicle(id);
    final uid = _uid;
    if (_client.canSync && uid != null) {
      try {
        final docs = await _client.getCollection(_collectionPath(uid));
        for (final doc in docs) {
          final v = Vehicle.fromJson(doc);
          final shouldBeActive = v.id == id;
          if (v.isActive != shouldBeActive) {
            await _client.setDocument(
              '${_collectionPath(uid)}/${v.id}',
              v.copyWith(isActive: shouldBeActive, userId: uid).toJson(),
            );
          }
        }
      } catch (e, stack) {
        CrashlyticsService.instance.recordError(
          e,
          stack,
          reason: 'FirestoreVehiclesRepository.setActiveVehicle failed',
        );
      }
    }
  }

  @override
  Future<Vehicle?> getActiveVehicle() async {
    final list = await getVehicles();
    if (list.isEmpty) return null;
    try {
      return list.firstWhere((v) => v.isActive);
    } catch (_) {
      return list.first;
    }
  }
}
