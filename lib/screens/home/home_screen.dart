import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/garage/garage_bloc.dart';
import '../../blocs/garage/garage_event.dart';
import '../../blocs/garage/garage_state.dart';
import '../../blocs/history/history_bloc.dart';
import '../../blocs/history/history_event.dart';
import '../../blocs/reminders/reminders_bloc.dart';
import '../../blocs/reminders/reminders_state.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/maintenance_record.dart';
import '../../data/models/service_reminder.dart';
import '../../data/models/vehicle.dart';
import '../history/add_edit_record_screen.dart';
import 'widgets/active_car_card.dart';
import 'widgets/attention_needed_card.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onNavigateToGarage;
  final VoidCallback? onNavigateToReminders;

  const HomeScreen({
    super.key,
    this.onNavigateToGarage,
    this.onNavigateToReminders,
  });

  void _showNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _onMileageClick(BuildContext context, Vehicle? activeCar) async {
    if (activeCar == null) {
      _showNotice(context, 'Спочатку додайте автомобіль у гараж');
      return;
    }
    AnalyticsService.instance.logVehicleAction(
      action: 'update_mileage',
      detail: activeCar.displayName,
    );

    final ctrl = TextEditingController(text: '${activeCar.currentMileage}');
    final formKey = GlobalKey<FormState>();

    final newMileage = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Оновити пробіг — ${activeCar.displayName}'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Поточний пробіг (км)',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final parsed = int.tryParse((v ?? '').trim());
              if (parsed == null || parsed < 0) {
                return 'Введіть коректний пробіг';
              }
              return null;
            },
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
              Navigator.of(ctx).pop(int.parse(ctrl.text.trim()));
            },
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );

    if (newMileage != null && context.mounted) {
      context.read<GarageBloc>().add(
            UpdateVehicleEvent(activeCar.copyWith(currentMileage: newMileage)),
          );
      _showNotice(context, 'Пробіг оновлено до $newMileage км');
    }
  }

  Future<void> _onMaintenanceClick(BuildContext context, Vehicle? activeCar) async {
    AnalyticsService.instance.logVehicleAction(
      action: 'add_maintenance',
      detail: activeCar?.displayName ?? 'none',
    );
    final result = await Navigator.of(context).push<MaintenanceRecord>(
      MaterialPageRoute(
        builder: (_) => AddEditRecordScreen(
          defaultVehicleId: activeCar?.id,
          vehicleName: activeCar?.displayName,
          currentMileage: activeCar?.currentMileage,
        ),
      ),
    );
    if (result != null && context.mounted) {
      context.read<HistoryBloc>().add(AddRecordEvent(result));
      if (activeCar != null && result.mileageAtService > activeCar.currentMileage) {
        context.read<GarageBloc>().add(
              UpdateVehicleEvent(
                activeCar.copyWith(currentMileage: result.mileageAtService),
              ),
            );
      }
      _showNotice(context, 'Запис "${result.title}" додано до історії!');
    }
  }

  void _onScheduleReminder(BuildContext context, ServiceReminder reminder) {
    AnalyticsService.instance.logVehicleAction(
      action: 'schedule_reminder',
      detail: reminder.title,
    );
    if (onNavigateToReminders != null) {
      onNavigateToReminders!();
    } else {
      _showNotice(context, 'Запис на: ${reminder.title}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final garageBloc = context.watch<GarageBloc?>();
    final activeCar = garageBloc != null && garageBloc.state is GarageLoaded
        ? (garageBloc.state as GarageLoaded).activeVehicle
        : null;

    final remindersBloc = context.watch<RemindersBloc?>();
    final activeReminders =
        remindersBloc != null && remindersBloc.state is RemindersLoaded
            ? (remindersBloc.state as RemindersLoaded)
                .activeForVehicle(activeCar?.id)
            : <ServiceReminder>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Greeting & Top Information Row
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 700;

              final titleInfo = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Ваш автомобіль під контролем',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Пробіг, обслуговування та важливі нагадування в одному місці.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );

              final metaControls = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showNotice(context, 'Документація та допомога'),
                    icon: const Icon(
                      Icons.help_outline,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Допомога та документація',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    '4 жовтня 2026',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );

              if (isWide) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: titleInfo),
                    const SizedBox(width: 16),
                    metaControls,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleInfo,
                  const SizedBox(height: 14),
                  metaControls,
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Two-column Content Section
          LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth > 860;

              if (isDesktop) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Active Car Card (wider column)
                    Expanded(
                      flex: 6,
                      child: ActiveCarCard(
                        vehicle: activeCar,
                        onUpdateMileage: () => _onMileageClick(context, activeCar),
                        onAddMaintenance: () => _onMaintenanceClick(context, activeCar),
                        onOpenGarage: onNavigateToGarage,
                        onOpenReminders: onNavigateToReminders,
                      ),
                    ),
                    const SizedBox(width: 24),
                    // Attention Needed Card
                    Expanded(
                      flex: 4,
                      child: AttentionNeededCard(
                        vehicle: activeCar,
                        reminders: activeReminders,
                        onCompleteReminder: (rem) => _onScheduleReminder(context, rem),
                        onViewAllReminders: onNavigateToReminders,
                      ),
                    ),
                  ],
                );
              }

              // Vertical stacked layout for small screens
              return Column(
                children: [
                  ActiveCarCard(
                    vehicle: activeCar,
                    onUpdateMileage: () => _onMileageClick(context, activeCar),
                    onAddMaintenance: () => _onMaintenanceClick(context, activeCar),
                    onOpenGarage: onNavigateToGarage,
                    onOpenReminders: onNavigateToReminders,
                  ),
                  const SizedBox(height: 20),
                  AttentionNeededCard(
                    vehicle: activeCar,
                    reminders: activeReminders,
                    onCompleteReminder: (rem) => _onScheduleReminder(context, rem),
                    onViewAllReminders: onNavigateToReminders,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
