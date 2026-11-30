import '../../data/models/service_reminder.dart';

abstract class RemindersEvent {
  const RemindersEvent();
}

class LoadReminders extends RemindersEvent {
  final String? vehicleId;
  const LoadReminders({this.vehicleId});
}

class AddReminderEvent extends RemindersEvent {
  final ServiceReminder reminder;
  const AddReminderEvent(this.reminder);
}

class UpdateReminderEvent extends RemindersEvent {
  final ServiceReminder reminder;
  const UpdateReminderEvent(this.reminder);
}

class ToggleReminderCompletedEvent extends RemindersEvent {
  final ServiceReminder reminder;
  const ToggleReminderCompletedEvent(this.reminder);
}

class DeleteReminderEvent extends RemindersEvent {
  final String id;
  const DeleteReminderEvent(this.id);
}
