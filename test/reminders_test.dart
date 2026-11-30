import 'package:flutter_test/flutter_test.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/blocs/reminders/reminders_bloc.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/blocs/reminders/reminders_event.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/blocs/reminders/reminders_state.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/data/models/service_reminder.dart';
import 'package:kpp_haladii_ostap_opt_3_autoservice/data/repositories/reminders_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ФВ 7 - Сервісні нагадування та RemindersBloc', () {
    test('Розрахунок статусу терміновості за пробігом і датою', () {
      final overdue = ServiceReminder(
        id: '1',
        vehicleId: 'car_1',
        title: 'ТО',
        targetMileage: 180000,
        createdAt: DateTime(2026, 1, 1),
      );
      expect(overdue.urgency(185000), ReminderUrgency.overdue);

      final warning = ServiceReminder(
        id: '2',
        vehicleId: 'car_1',
        title: 'Олива',
        targetMileage: 185450,
        createdAt: DateTime(2026, 1, 1),
      );
      expect(warning.urgency(185000), ReminderUrgency.warning);

      final normal = ServiceReminder(
        id: '3',
        vehicleId: 'car_1',
        title: 'ГРМ',
        targetMileage: 210000,
        createdAt: DateTime(2026, 1, 1),
      );
      expect(normal.urgency(185000), ReminderUrgency.normal);
    });

    test('RemindersBloc завантажує, додає та позначає нагадування виконаним', () async {
      final repo = LocalRemindersRepository();
      final bloc = RemindersBloc(remindersRepository: repo);

      bloc.add(const LoadReminders());
      await expectLater(
        bloc.stream,
        emitsThrough(isA<RemindersLoaded>()),
      );

      final newReminder = ServiceReminder(
        id: 'rem_test',
        vehicleId: 'car_1',
        title: 'Заміна свічок',
        targetMileage: 200000,
        intervalKm: 30000,
        createdAt: DateTime(2026, 11, 1),
      );

      bloc.add(AddReminderEvent(newReminder));
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<RemindersState>(
            (s) =>
                s is RemindersLoaded &&
                s.reminders.any((r) => r.id == 'rem_test' && !r.isCompleted),
          ),
        ),
      );

      bloc.add(ToggleReminderCompletedEvent(newReminder));
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<RemindersState>(
            (s) =>
                s is RemindersLoaded &&
                s.reminders.any((r) => r.id == 'rem_test' && r.isCompleted),
          ),
        ),
      );

      await bloc.close();
    });
  });
}
