import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/service_reminder.dart';
import '../../../data/models/vehicle.dart';

class AttentionNeededCard extends StatelessWidget {
  final Vehicle? vehicle;
  final List<ServiceReminder> reminders;
  final VoidCallback? onScheduleOilChange;
  final VoidCallback? onScheduleDiagnostics;
  final ValueChanged<ServiceReminder>? onCompleteReminder;
  final VoidCallback? onViewAllReminders;

  const AttentionNeededCard({
    super.key,
    this.vehicle,
    this.reminders = const [],
    this.onScheduleOilChange,
    this.onScheduleDiagnostics,
    this.onCompleteReminder,
    this.onViewAllReminders,
  });

  @override
  Widget build(BuildContext context) {
    final activeReminders = reminders.where((r) => !r.isCompleted).toList();
    final currentMileage = vehicle?.currentMileage ?? 0;

    // Сортуємо за терміновістю: прострочені -> попередження -> звичайні
    activeReminders.sort((a, b) =>
        a.urgency(currentMileage).index.compareTo(b.urgency(currentMileage).index));

    final topReminders = activeReminders.take(2).toList();

    return AppCard(
      padding: const EdgeInsets.all(22),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Потребує уваги',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppBadge.neutral(
                text: '${activeReminders.length} ${_taskWord(activeReminders.length)}',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            vehicle != null
                ? 'Нагадування для ${vehicle!.displayName}'
                : 'Нагадування для автомобіля',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),

          if (topReminders.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 20, color: Color(0xFF047857)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Усі планові ТО виконано! Прострочених завдань немає.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(topReminders.length, (idx) {
              final rem = topReminders[idx];
              return Padding(
                padding: EdgeInsets.only(bottom: idx == 0 && topReminders.length > 1 ? 14 : 0),
                child: _AttentionItem(
                  reminder: rem,
                  currentMileage: currentMileage,
                  onAction: () {
                    if (onCompleteReminder != null) {
                      onCompleteReminder!(rem);
                    } else if (idx == 0 && onScheduleOilChange != null) {
                      onScheduleOilChange!();
                    } else if (onScheduleDiagnostics != null) {
                      onScheduleDiagnostics!();
                    }
                  },
                ),
              );
            }),

          const SizedBox(height: 18),

          InkWell(
            onTap: onViewAllReminders,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.arrow_forward, size: 15, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Усі нагадування',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _taskWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'завдання';
    if (count % 10 >= 2 && count % 10 <= 4 && (count % 100 < 10 || count % 100 >= 20)) {
      return 'завдання';
    }
    return 'завдань';
  }
}

class _AttentionItem extends StatelessWidget {
  final ServiceReminder reminder;
  final int currentMileage;
  final VoidCallback onAction;

  const _AttentionItem({
    required this.reminder,
    required this.currentMileage,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final urgency = reminder.urgency(currentMileage);
    final remKm = reminder.remainingKm(currentMileage);
    final remDays = reminder.remainingDays();

    late final Color bg;
    late final Color border;
    late final Color accent;
    late final IconData icon;

    switch (urgency) {
      case ReminderUrgency.overdue:
        bg = AppColors.dangerBg;
        border = AppColors.dangerBorder;
        accent = AppColors.dangerText;
        icon = Icons.error_outline;
        break;
      case ReminderUrgency.warning:
        bg = AppColors.warningBg;
        border = AppColors.warningBorder;
        accent = AppColors.warningIcon;
        icon = Icons.warning_amber_rounded;
        break;
      case ReminderUrgency.normal:
      case ReminderUrgency.completed:
        bg = AppColors.infoBg;
        border = AppColors.border;
        accent = AppColors.primary;
        icon = Icons.notifications_outlined;
        break;
    }

    String subtitle;
    if (remKm != null) {
      subtitle = remKm <= 0
          ? 'Прострочено на ${remKm.abs()} км'
          : 'Залишилось $remKm км';
    } else if (remDays != null) {
      subtitle = remDays < 0
          ? 'Прострочено на ${remDays.abs()} дн.'
          : 'Через $remDays дн.';
    } else {
      subtitle = 'Заплановано';
    }

    String targetLabel = '';
    if (reminder.targetMileage != null) {
      targetLabel = 'На пробігу ${reminder.targetMileage} км';
    } else if (reminder.targetDate != null) {
      final d = reminder.targetDate!;
      targetLabel =
          'Термін: ${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reminder.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          if (reminder.description != null && reminder.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reminder.description!,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  targetLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: accent,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onAction,
                child: Text(
                  'Запланувати',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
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
