import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_reminder.dart';

abstract class RemindersRepository {
  Future<List<ServiceReminder>> getReminders({String? vehicleId});
  Future<ServiceReminder> addReminder(ServiceReminder reminder);
  Future<ServiceReminder> updateReminder(ServiceReminder reminder);
  Future<void> deleteReminder(String id);
}

class LocalRemindersRepository implements RemindersRepository {
  static const String _storageKey = 'saved_service_reminders_v1';

  final List<ServiceReminder> _initialReminders = [
    ServiceReminder(
      id: 'rem_1',
      vehicleId: 'car_1',
      title: 'Заміна оливи',
      description: 'Замініть моторну оливу та оливний фільтр до наступної тривалої поїздки.',
      targetMileage: 184950,
      intervalKm: 10000,
      intervalMonths: 12,
      isCompleted: false,
      createdAt: DateTime(2026, 4, 15),
    ),
    ServiceReminder(
      id: 'rem_2',
      vehicleId: 'car_1',
      title: 'Діагностика ходової',
      description: 'Планова перевірка підвіски. Рекомендовано записатися на діагностику.',
      targetDate: DateTime(2026, 10, 1),
      intervalMonths: 6,
      isCompleted: false,
      createdAt: DateTime(2026, 4, 1),
    ),
    ServiceReminder(
      id: 'rem_3',
      vehicleId: 'car_1',
      title: 'Заміна ременя ГРМ',
      description: 'Остання заміна на пробігу 150 000 км.',
      targetMileage: 210000,
      intervalKm: 60000,
      isCompleted: false,
      createdAt: DateTime(2025, 6, 10),
    ),
  ];

  @override
  Future<List<ServiceReminder>> getReminders({String? vehicleId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dataStr = prefs.getString(_storageKey);
      if (dataStr != null && dataStr.isNotEmpty) {
        final List<dynamic> list = jsonDecode(dataStr);
        final reminders = list
            .map((item) => ServiceReminder.fromJson(item as Map<String, dynamic>))
            .toList();
        if (reminders.isNotEmpty) {
          if (vehicleId != null && vehicleId.isNotEmpty) {
            return reminders.where((r) => r.vehicleId == vehicleId).toList();
          }
          return reminders;
        }
      }
    } catch (_) {}

    await _saveToStorage(_initialReminders);
    if (vehicleId != null && vehicleId.isNotEmpty) {
      return _initialReminders.where((r) => r.vehicleId == vehicleId).toList();
    }
    return List.from(_initialReminders);
  }

  @override
  Future<ServiceReminder> addReminder(ServiceReminder reminder) async {
    final list = await getReminders();
    list.insert(0, reminder);
    await _saveToStorage(list);
    return reminder;
  }

  @override
  Future<ServiceReminder> updateReminder(ServiceReminder reminder) async {
    final list = await getReminders();
    final updated = list.map((r) => r.id == reminder.id ? reminder : r).toList();
    await _saveToStorage(updated);
    return reminder;
  }

  @override
  Future<void> deleteReminder(String id) async {
    final list = await getReminders();
    final updated = list.where((r) => r.id != id).toList();
    await _saveToStorage(updated);
  }

  Future<void> _saveToStorage(List<ServiceReminder> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = list.map((r) => r.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (_) {}
  }
}
