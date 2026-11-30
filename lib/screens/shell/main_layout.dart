import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/garage/garage_bloc.dart';
import '../../blocs/garage/garage_event.dart';
import '../../blocs/garage/garage_state.dart';
import '../../blocs/history/history_bloc.dart';
import '../../blocs/history/history_event.dart';
import '../../core/services/analytics_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/maintenance_record.dart';
import '../garage/garage_screen.dart';
import '../history/add_edit_record_screen.dart';
import '../history/history_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../reminders/reminders_screen.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/app_top_bar.dart';

class MainLayout extends StatefulWidget {
  final int initialIndex;

  const MainLayout({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  late int _currentIndex;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _logCurrentTab(_currentIndex);
  }

  void _logCurrentTab(int index) {
    const tabNames = [
      'HomeScreen',
      'GarageScreen',
      'HistoryScreen',
      'ProfileScreen',
      'RemindersScreen',
    ];
    if (index >= 0 && index < tabNames.length) {
      AnalyticsService.instance.logScreenView(screenName: tabNames[index]);
    }
  }

  void _onSelectTab(int index) {
    setState(() {
      _currentIndex = index;
    });
    _logCurrentTab(index);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  String get _currentTitle {
    switch (_currentIndex) {
      case 0:
        return 'Головна панель';
      case 1:
        return 'Гараж';
      case 2:
        return 'Історія';
      case 3:
        return 'Профіль та Безпека';
      case 4:
        return 'Нагадування';
      default:
        return 'AutoLog';
    }
  }

  Future<void> _onTopBarAddRecord() async {
    final garageState = context.read<GarageBloc>().state;
    final activeCar =
        garageState is GarageLoaded ? garageState.activeVehicle : null;
    final result = await Navigator.of(context).push<MaintenanceRecord>(
      MaterialPageRoute(
        builder: (_) => AddEditRecordScreen(
          defaultVehicleId: activeCar?.id,
          vehicleName: activeCar?.displayName,
          currentMileage: activeCar?.currentMileage,
        ),
      ),
    );
    if (result != null && mounted) {
      context.read<HistoryBloc>().add(AddRecordEvent(result));
      if (activeCar != null && result.mileageAtService > activeCar.currentMileage) {
        context.read<GarageBloc>().add(
              UpdateVehicleEvent(
                activeCar.copyWith(currentMileage: result.mileageAtService),
              ),
            );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Запис "${result.title}" додано до журналу!'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return HomeScreen(
          onNavigateToGarage: () => _onSelectTab(1),
          onNavigateToReminders: () => _onSelectTab(4),
        );
      case 1:
        return const GarageScreen();
      case 2:
        return const HistoryScreen();
      case 3:
        return const ProfileScreen();
      case 4:
        return const RemindersScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 840;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          drawer: isDesktop
              ? null
              : Drawer(
                  child: AppSidebar(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _onSelectTab,
                    showBottomTip: _currentIndex == 0,
                  ),
                ),
          body: Row(
            children: [
              // Permanent Sidebar on Desktop / Web
              if (isDesktop)
                AppSidebar(
                  selectedIndex: _currentIndex,
                  onDestinationSelected: _onSelectTab,
                  showBottomTip: _currentIndex == 0,
                ),

              // Main Application View
              Expanded(
                child: Column(
                  children: [
                    // Top Navigation Bar
                    AppTopBar(
                      title: _currentTitle,
                      isDashboard: _currentIndex == 0,
                      onOpenMenu: isDesktop ? null : () => _scaffoldKey.currentState?.openDrawer(),
                      onAddRecord: _onTopBarAddRecord,
                    ),

                    // Scrollable Page Content
                    Expanded(
                      child: _buildCurrentPage(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
