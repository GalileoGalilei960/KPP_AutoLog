import '../../data/models/service_reminder.dart';

abstract class RemindersState {
  const RemindersState();
}

class RemindersInitial extends RemindersState {
  const RemindersInitial();
}

class RemindersLoading extends RemindersState {
  const RemindersLoading();
}

class RemindersLoaded extends RemindersState {
  final List<ServiceReminder> reminders;

  const RemindersLoaded({required this.reminders});

  List<ServiceReminder> activeForVehicle(String? vehicleId) {
    return reminders
        .where((r) => !r.isCompleted && (vehicleId == null || r.vehicleId == vehicleId))
        .toList();
  }

  List<ServiceReminder> completedForVehicle(String? vehicleId) {
    return reminders
        .where((r) => r.isCompleted && (vehicleId == null || r.vehicleId == vehicleId))
        .toList();
  }
}

class RemindersError extends RemindersState {
  final String message;
  const RemindersError(this.message);
}
