import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/garage/garage_bloc.dart';
import '../../blocs/garage/garage_state.dart';
import '../../blocs/reminders/reminders_bloc.dart';
import '../../blocs/reminders/reminders_event.dart';
import '../../blocs/reminders/reminders_state.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../../data/models/service_reminder.dart';
import '../../data/models/vehicle.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _showCompleted = false;

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(screenName: 'RemindersScreen');
  }

  Future<void> _onAddReminder(BuildContext context, Vehicle activeCar) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final intervalKmCtrl = TextEditingController(text: '10000');
    final intervalMonthsCtrl = TextEditingController(text: '12');
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<ServiceReminder>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Нове нагадування'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Задайте інтервал за пробігом або часом для ${activeCar.displayName}.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Назва',
                    hint: 'Заміна паливного фільтра',
                    controller: titleCtrl,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Введіть назву' : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Опис (необов’язково)',
                    hint: 'Регламентна заміна розхідників',
                    controller: descCtrl,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Інтервал (км)',
                          hint: '10000',
                          controller: intervalKmCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Інтервал (місяців)',
                          hint: '12',
                          controller: intervalMonthsCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Відлік почнеться від поточного пробігу ${activeCar.currentMileage} км та сьогоднішньої дати.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final km = int.tryParse(intervalKmCtrl.text.trim());
              final months = int.tryParse(intervalMonthsCtrl.text.trim());
              if ((km == null || km <= 0) && (months == null || months <= 0)) {
                return;
              }
              final now = DateTime.now();
              final targetMileage =
                  (km != null && km > 0) ? activeCar.currentMileage + km : null;
              final targetDate = (months != null && months > 0)
                  ? DateTime(now.year, now.month + months, now.day)
                  : null;

              Navigator.of(ctx).pop(
                ServiceReminder(
                  id: 'rem_${now.millisecondsSinceEpoch}',
                  vehicleId: activeCar.id,
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                  targetMileage: targetMileage,
                  targetDate: targetDate,
                  intervalKm: km,
                  intervalMonths: months,
                  isCompleted: false,
                  createdAt: now,
                ),
              );
            },
            child: const Text('Створити'),
          ),
        ],
      ),
    );

    if (created != null && context.mounted) {
      context.read<RemindersBloc>().add(AddReminderEvent(created));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Нагадування "${created.title}" створено!'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final garageState = context.watch<GarageBloc>().state;
    final activeCar =
        garageState is GarageLoaded ? garageState.activeVehicle : null;

    return BlocBuilder<RemindersBloc, RemindersState>(
      builder: (context, state) {
        if (state is RemindersLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is RemindersError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.message),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      context.read<RemindersBloc>().add(const LoadReminders()),
                  child: const Text('Спробувати знову'),
                ),
              ],
            ),
          );
        }

        final activeList = state is RemindersLoaded
            ? state.activeForVehicle(activeCar?.id)
            : <ServiceReminder>[];
        final completedList = state is RemindersLoaded
            ? state.completedForVehicle(activeCar?.id)
            : <ServiceReminder>[];
        final displayedList = _showCompleted ? completedList : activeList;
        final currentMileage = activeCar?.currentMileage ?? 0;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'План обслуговування',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activeCar != null
                              ? '${activeCar.displayName} · Поточний пробіг ${activeCar.currentMileage} км'
                              : 'Додайте авто для планування ТО',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (activeCar != null)
                    AppButton.primary(
                      text: '+ Додати нагадування',
                      onPressed: () => _onAddReminder(context, activeCar),
                    ),
                ],
              ),
              const SizedBox(height: 20),

              // Tabs: Активні / Виконані
              Row(
                children: [
                  ChoiceChip(
                    label: Text('Активні (${activeList.length})'),
                    selected: !_showCompleted,
                    onSelected: (_) => setState(() => _showCompleted = false),
                    selectedColor: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    label: Text('Виконані (${completedList.length})'),
                    selected: _showCompleted,
                    onSelected: (_) => setState(() => _showCompleted = true),
                    selectedColor: AppColors.primaryLight,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (displayedList.isEmpty)
                AppCard(
                  padding: const EdgeInsets.all(36),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.notifications_none,
                          size: 48,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _showCompleted
                              ? 'Виконаних нагадувань поки немає'
                              : 'Активних нагадувань немає',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...displayedList.map(
                  (reminder) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ReminderCard(
                      reminder: reminder,
                      currentMileage: currentMileage,
                      onToggle: () => context
                          .read<RemindersBloc>()
                          .add(ToggleReminderCompletedEvent(reminder)),
                      onDelete: () => context
                          .read<RemindersBloc>()
                          .add(DeleteReminderEvent(reminder.id)),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final ServiceReminder reminder;
  final int currentMileage;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _ReminderCard({
    required this.reminder,
    required this.currentMileage,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final urgency = reminder.urgency(currentMileage);
    final progress = reminder.progress(currentMileage);
    final remKm = reminder.remainingKm(currentMileage);
    final remDays = reminder.remainingDays();

    late final Color badgeBg;
    late final Color badgeFg;
    late final IconData icon;
    switch (urgency) {
      case ReminderUrgency.overdue:
        badgeBg = AppColors.dangerBg;
        badgeFg = AppColors.dangerText;
        icon = Icons.error_outline;
        break;
      case ReminderUrgency.warning:
        badgeBg = AppColors.warningBg;
        badgeFg = AppColors.warningIcon;
        icon = Icons.warning_amber_rounded;
        break;
      case ReminderUrgency.normal:
        badgeBg = AppColors.primaryLight;
        badgeFg = AppColors.primary;
        icon = Icons.notifications_outlined;
        break;
      case ReminderUrgency.completed:
        badgeBg = const Color(0xFFECFDF5);
        badgeFg = const Color(0xFF047857);
        icon = Icons.check_circle_outline;
        break;
    }

    String statusText;
    if (reminder.isCompleted) {
      statusText = 'Виконано';
    } else if (remKm != null) {
      statusText = remKm <= 0
          ? 'Прострочено на ${remKm.abs()} км'
          : 'Залишилось $remKm км';
    } else if (remDays != null) {
      statusText = remDays < 0
          ? 'Прострочено на ${remDays.abs()} дн.'
          : 'Через $remDays дн.';
    } else {
      statusText = 'Заплановано';
    }

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: badgeFg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reminder.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: badgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: AppColors.textSecondary),
                onPressed: onDelete,
                tooltip: 'Видалити',
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: AppColors.border,
            valueColor: AlwaysStoppedAnimation<Color>(badgeFg),
          ),
          if (reminder.description != null &&
              reminder.description!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              reminder.description!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Checkbox(
                value: reminder.isCompleted,
                onChanged: (_) => onToggle(),
              ),
              GestureDetector(
                onTap: onToggle,
                child: const Text(
                  'Позначити як виконане',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
