import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../vendor_dashboard/application/selected_company_provider.dart';
import '../../vendor_dashboard/application/vendor_contracts_provider.dart';
import '../../vendor_dashboard/domain/vendor_contract_models.dart';
import '../../vendor_dashboard/domain/vendor_dashboard_models.dart';
import '../../vendor_dashboard/presentation/dismissible_contract_card.dart';

/// Filtros rápidos de la agenda del vendor.
enum _ScheduleFilter { all, pendingApproval }

/// Clave usada en el mapa de conteos para el grupo "sin programar".
const String _unscheduledKey = 'unscheduled';

/// Pestaña de agenda del vendor: tira de días (semana pasada + próxima semana)
/// con las tareas (contratos) programadas para el día seleccionado, más un
/// grupo "Sin programar" para los contratos sin fechas.
///
/// Se usa embebida dentro del `Scaffold` de [HomeScreen], por lo que no define
/// su propio `Scaffold`. Por defecto selecciona el día actual y desplaza la
/// tira para dejarlo visible. Incluye un filtro para ver solo los contratos
/// pendientes de aprobación.
class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  /// Días hacia el pasado (además de hoy).
  static const int _pastDays = 6;

  /// Días hacia el futuro.
  static const int _futureDays = 7;

  /// Ancho de cada píldora de día + separador (para el auto-scroll).
  static const double _dayExtent = 58 + 10;

  /// `null` significa que el grupo "Sin programar" está seleccionado.
  DateTime? _selectedDay;
  _ScheduleFilter _filter = _ScheduleFilter.all;
  final ScrollController _weekController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedDay = _dateOnly(DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToToday());
  }

  @override
  void dispose() {
    _weekController.dispose();
    super.dispose();
  }

  List<DateTime> get _days {
    final today = _dateOnly(DateTime.now());
    return [
      for (var i = _pastDays; i >= 1; i--) today.subtract(Duration(days: i)),
      today,
      for (var i = 1; i <= _futureDays; i++) today.add(Duration(days: i)),
    ];
  }

  void _scrollToToday() {
    if (!_weekController.hasClients) return;
    final viewport = _weekController.position.viewportDimension;
    // "Hoy" es el índice [_pastDays] y arranca tras el padding izquierdo (20).
    final center = 20 + (_pastDays * _dayExtent) + 29;
    final target = center - (viewport / 2);
    _weekController.jumpTo(
      target.clamp(0.0, _weekController.position.maxScrollExtent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final selectedCompany = ref.watch(selectedCompanyProvider);
    final contractsState = ref.watch(vendorContractsProvider);

    final days = _days;
    final data = contractsState.asData?.value;
    final counts = <String, int>{};
    if (data != null && selectedCompany != null) {
      for (final day in days) {
        counts[_keyFor(day)] = _tasksFor(data, day).length;
      }
      counts[_unscheduledKey] = _tasksFor(data, null).length;
    }

    final headerLabel = _selectedDay == null
        ? l10n.scheduleUnscheduledTitle
        : _capitalize(DateFormat.yMMMMEEEEd(locale).format(_selectedDay!));

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.read(vendorContractsProvider.notifier).refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.scheduleHeaderTitle,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      headerLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.lightGray.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _WeekStrip(
                controller: _weekController,
                days: days,
                selectedDay: _selectedDay,
                counts: counts,
                locale: locale,
                onSelectDay: (day) => setState(() => _selectedDay = day),
                onSelectUnscheduled: () =>
                    setState(() => _selectedDay = null),
              ),
            ),
            SliverToBoxAdapter(
              child: _FilterChips(
                filter: _filter,
                onChanged: (filter) => setState(() => _filter = filter),
              ),
            ),
            if (selectedCompany == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ScheduleMessage(
                  message: l10n.vendorSelectCompanyEmptyMessage,
                ),
              )
            else
              ..._tasksSlivers(context, l10n, contractsState),
            const SliverPadding(padding: EdgeInsets.only(bottom: 110)),
          ],
        ),
      ),
    );
  }

  List<Widget> _tasksSlivers(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<VendorContractsState> contractsState,
  ) {
    return contractsState.when(
      skipLoadingOnRefresh: true,
      data: (state) {
        final tasks = _tasksFor(state, _selectedDay);
        final isUnscheduled = _selectedDay == null;
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isUnscheduled
                        ? l10n.scheduleUnscheduledTitle
                        : l10n.scheduleDayTasksTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.scheduleTaskCount(tasks.length),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (tasks.isEmpty)
            SliverToBoxAdapter(
              child: _ScheduleMessage(
                message: isUnscheduled
                    ? l10n.scheduleNoUnscheduled
                    : _filter == _ScheduleFilter.pendingApproval
                    ? l10n.scheduleNoPendingForDay
                    : l10n.scheduleNoTasksForDay,
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final contract = tasks[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == tasks.length - 1 ? 0 : 12,
                    ),
                    child: DismissibleContractCard(
                      contract: contract,
                      onTap: () =>
                          context.push(AppRoutes.vendorContract(contract.id)),
                    ),
                  );
                }, childCount: tasks.length),
              ),
            ),
          if (state.hasMore || state.isLoadingMore)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: state.isLoadingMore
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : TextButton(
                          onPressed: () => ref
                              .read(vendorContractsProvider.notifier)
                              .loadMore(),
                          child: Text(l10n.dashboardLoadingMoreContracts),
                        ),
                ),
              ),
            ),
        ];
      },
      loading: () => [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (error, stack) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _ScheduleMessage(
            message: _scheduleErrorMessage(l10n, error),
            actionLabel: l10n.vendorLinksRetryButton,
            onAction: () => ref.invalidate(vendorContractsProvider),
          ),
        ),
      ],
    );
  }

  /// Contratos del grupo seleccionado ([day] `null` = sin programar),
  /// respetando el filtro activo.
  List<VendorContract> _tasksFor(VendorContractsState state, DateTime? day) {
    final tasks =
        state.contracts.where((contract) {
          if (_filter == _ScheduleFilter.pendingApproval &&
              contract.status.toUpperCase() != 'PENDING_APPROVAL') {
            return false;
          }
          if (day == null) {
            return contract.startDate == null && contract.endDate == null;
          }
          return _occursOn(contract, day);
        }).toList()..sort((a, b) {
          final aDate = a.startDate ?? a.endDate;
          final bDate = b.startDate ?? b.endDate;
          if (aDate == null && bDate == null) {
            return a.displayName.toLowerCase().compareTo(
              b.displayName.toLowerCase(),
            );
          }
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        });
    return tasks;
  }

  /// Un contrato "ocurre" un día si el día cae dentro de su rango de fechas.
  /// Los contratos sin fecha no ocurren ningún día: van al grupo
  /// "Sin programar".
  bool _occursOn(VendorContract contract, DateTime day) {
    final start = contract.startDate;
    final end = contract.endDate;
    if (start == null && end == null) return false;
    final from = _dateOnly(start ?? end!);
    final to = _dateOnly(end ?? start!);
    final target = _dateOnly(day);
    return !target.isBefore(from) && !target.isAfter(to);
  }
}

/// Tira horizontal con los días (semana pasada + próxima) y el grupo
/// "Sin programar" al final.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.controller,
    required this.days,
    required this.selectedDay,
    required this.counts,
    required this.locale,
    required this.onSelectDay,
    required this.onSelectUnscheduled,
  });

  final ScrollController controller;
  final List<DateTime> days;
  final DateTime? selectedDay;
  final Map<String, int> counts;
  final String locale;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onSelectUnscheduled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: days.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == days.length) {
            return _UnscheduledPill(
              selected: selectedDay == null,
              taskCount: counts[_unscheduledKey] ?? 0,
              onTap: onSelectUnscheduled,
            );
          }
          final day = days[index];
          return _DayPill(
            day: day,
            selected: selectedDay != null && _isSameDay(day, selectedDay!),
            isToday: _isSameDay(day, DateTime.now()),
            taskCount: counts[_keyFor(day)] ?? 0,
            locale: locale,
            onTap: () => onSelectDay(day),
          );
        },
      ),
    );
  }
}

/// Píldora individual de un día con abreviatura, número y contador de tareas.
class _DayPill extends StatelessWidget {
  const _DayPill({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.taskCount,
    required this.locale,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final int taskCount;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final weekday = _capitalize(DateFormat.E(locale).format(day));
    final dayNumber = DateFormat.d(locale).format(day);

    final Color background = selected
        ? AppColors.primary
        : AppColors.darkSurface;
    final Color border = selected
        ? AppColors.primary
        : isToday
        ? AppColors.cyan.withValues(alpha: 0.6)
        : AppColors.white.withValues(alpha: 0.08);
    final Color labelColor = selected
        ? AppColors.white
        : AppColors.lightGray.withValues(alpha: 0.75);

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${DateFormat.yMMMMEEEEd(locale).format(day)} · '
          '${AppLocalizations.of(context)!.scheduleTaskCount(taskCount)}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 58,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: border,
            width: selected || isToday ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    weekday,
                    style: textTheme.labelSmall?.copyWith(
                      color: labelColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dayNumber,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  _DayBadge(count: taskCount, selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Píldora del grupo "Sin programar".
class _UnscheduledPill extends StatelessWidget {
  const _UnscheduledPill({
    required this.selected,
    required this.taskCount,
    required this.onTap,
  });

  final bool selected;
  final int taskCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    final Color background = selected
        ? AppColors.primary
        : AppColors.darkSurface;
    final Color border = selected
        ? AppColors.primary
        : AppColors.white.withValues(alpha: 0.08);
    final Color fg = selected
        ? AppColors.white
        : AppColors.lightGray.withValues(alpha: 0.8);

    return Semantics(
      button: true,
      selected: selected,
      label: '${l10n.scheduleUnscheduled} · ${l10n.scheduleTaskCount(taskCount)}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: 96,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: selected ? 1.5 : 1),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy_rounded, size: 20, color: fg),
                  const SizedBox(height: 4),
                  Text(
                    l10n.scheduleUnscheduled,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _DayBadge(count: taskCount, selected: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Indicador de cantidad de tareas del día (número en píldora).
class _DayBadge extends StatelessWidget {
  const _DayBadge({required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    if (count == 0) {
      return const SizedBox(height: 16);
    }
    final Color bg = selected
        ? AppColors.white.withValues(alpha: 0.22)
        : AppColors.cyan.withValues(alpha: 0.18);
    final Color fg = selected ? AppColors.white : AppColors.cyan;
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      alignment: Alignment.center,
      child: Text(
        '$count',
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Fila de chips de filtro (todos / pendientes de aprobación).
class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.filter, required this.onChanged});

  final _ScheduleFilter filter;
  final ValueChanged<_ScheduleFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          _FilterChip(
            label: l10n.scheduleFilterAll,
            selected: filter == _ScheduleFilter.all,
            onTap: () => onChanged(_ScheduleFilter.all),
          ),
          const SizedBox(width: 10),
          _FilterChip(
            label: l10n.scheduleFilterPending,
            icon: Icons.hourglass_top_rounded,
            selected: filter == _ScheduleFilter.pendingApproval,
            onTap: () => onChanged(_ScheduleFilter.pendingApproval),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final Color bg = selected
        ? AppColors.cyan.withValues(alpha: 0.16)
        : AppColors.darkSurface;
    final Color border = selected
        ? AppColors.cyan.withValues(alpha: 0.6)
        : AppColors.white.withValues(alpha: 0.08);
    final Color fg = selected
        ? AppColors.cyan
        : AppColors.lightGray.withValues(alpha: 0.8);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScheduleMessage extends StatelessWidget {
  const _ScheduleMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_available_rounded,
              size: 40,
              color: AppColors.lightGray.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _keyFor(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1);
}

String _scheduleErrorMessage(AppLocalizations l10n, Object error) {
  if (error is VendorDashboardException) {
    return switch (error.type) {
      VendorDashboardErrorType.unauthorized => l10n.errorSessionExpired,
      VendorDashboardErrorType.forbidden => l10n.dashboardErrorForbidden,
      VendorDashboardErrorType.notFound => l10n.dashboardErrorNotFound,
      VendorDashboardErrorType.badRequest =>
        l10n.contractStatusErrorInvalidTransition,
      VendorDashboardErrorType.network => l10n.errorNetwork,
      VendorDashboardErrorType.unknown => l10n.dashboardErrorUnknown,
    };
  }
  return l10n.dashboardErrorUnknown;
}
