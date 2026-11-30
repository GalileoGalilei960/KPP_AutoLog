import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/reminders_repository.dart';
import 'reminders_event.dart';
import 'reminders_state.dart';

class RemindersBloc extends Bloc<RemindersEvent, RemindersState> {
  final RemindersRepository remindersRepository;

  RemindersBloc({required this.remindersRepository})
      : super(const RemindersInitial()) {
    on<LoadReminders>(_onLoadReminders);
    on<AddReminderEvent>(_onAddReminder);
    on<UpdateReminderEvent>(_onUpdateReminder);
    on<ToggleReminderCompletedEvent>(_onToggleCompleted);
    on<DeleteReminderEvent>(_onDeleteReminder);
  }

  Future<void> _onLoadReminders(
    LoadReminders event,
    Emitter<RemindersState> emit,
  ) async {
    emit(const RemindersLoading());
    try {
      final list = await remindersRepository.getReminders(
        vehicleId: event.vehicleId,
      );
      emit(RemindersLoaded(reminders: list));
    } catch (e) {
      emit(RemindersError('Не вдалося завантажити нагадування: $e'));
    }
  }

  Future<void> _onAddReminder(
    AddReminderEvent event,
    Emitter<RemindersState> emit,
  ) async {
    try {
      await remindersRepository.addReminder(event.reminder);
      final list = await remindersRepository.getReminders();
      emit(RemindersLoaded(reminders: list));
    } catch (e) {
      emit(RemindersError('Не вдалося створити нагадування: $e'));
    }
  }

  Future<void> _onUpdateReminder(
    UpdateReminderEvent event,
    Emitter<RemindersState> emit,
  ) async {
    try {
      await remindersRepository.updateReminder(event.reminder);
      final list = await remindersRepository.getReminders();
      emit(RemindersLoaded(reminders: list));
    } catch (e) {
      emit(RemindersError('Не вдалося оновити нагадування: $e'));
    }
  }

  Future<void> _onToggleCompleted(
    ToggleReminderCompletedEvent event,
    Emitter<RemindersState> emit,
  ) async {
    try {
      final toggled = event.reminder.copyWith(
        isCompleted: !event.reminder.isCompleted,
      );
      await remindersRepository.updateReminder(toggled);
      final list = await remindersRepository.getReminders();
      emit(RemindersLoaded(reminders: list));
    } catch (e) {
      emit(RemindersError('Не вдалося змінити статус нагадування: $e'));
    }
  }

  Future<void> _onDeleteReminder(
    DeleteReminderEvent event,
    Emitter<RemindersState> emit,
  ) async {
    try {
      await remindersRepository.deleteReminder(event.id);
      final list = await remindersRepository.getReminders();
      emit(RemindersLoaded(reminders: list));
    } catch (e) {
      emit(RemindersError('Не вдалося видалити нагадування: $e'));
    }
  }
}
