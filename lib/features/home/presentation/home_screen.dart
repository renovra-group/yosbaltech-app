import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/app_feedback.dart';
import '../../../l10n/app_localizations.dart';
import '../../ai_assistant/presentation/ai_conversations_screen.dart';
import '../../auth/application/user_role_provider.dart';
import '../../auth/application/vendor_auth_provider.dart';
import '../../auth/domain/user_role.dart';
import '../../messaging/application/chat_conversations_provider.dart';
import '../../messaging/presentation/messaging_screen.dart';
import '../../payroll/presentation/payroll_screen.dart';
import '../../schedule/presentation/schedule_screen.dart';
import '../../vendor_dashboard/application/selected_company_provider.dart';
import '../../vendor_dashboard/application/vendor_contracts_provider.dart';
import '../../vendor_dashboard/application/vendor_dashboard_provider.dart';
import '../../vendor_dashboard/domain/vendor_contract_models.dart';
import '../../vendor_dashboard/domain/vendor_dashboard_models.dart';
import '../../vendor_dashboard/presentation/dismissible_contract_card.dart';
import '../../vendor_profile/application/vendor_profile_provider.dart';
import 'widgets/home_bottom_nav.dart';
import 'widgets/home_dashboard_skeleton.dart';
import 'widgets/progress_overview_card.dart';
import 'widgets/project_card.dart';
import 'widgets/stat_card.dart';
import 'widgets/vendor_bottom_nav.dart';

/// Pantalla raíz de `/`.
///
/// Para el rol vendor expone 4 destinos reales (Inicio, Agenda, Mensajes,
/// Chat IA)
/// con cambio de pestaña mediante [VendorBottomNav]. Para el resto de roles
/// conserva la barra flotante estática original ("Panel" siempre activo).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _vendorTabIndex = 0;

  void _showComingSoon(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    AppFeedback.info(context, message: l10n.comingSoon);
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = ref.watch(userRoleProvider) == UserRole.vendor;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      extendBody: true,
      bottomNavigationBar: isVendor
          ? VendorBottomNav(
              currentIndex: _vendorTabIndex,
              // Total de no leídos del chat: se actualiza en vivo aunque la
              // pestaña de mensajes no esté visible (vive fuera del stack).
              messagesBadge: ref.watch(chatTotalUnreadProvider),
              onTap: (index) => setState(() => _vendorTabIndex = index),
            )
          : HomeBottomNav(onComingSoon: () => _showComingSoon(context)),
      body: isVendor
          ? IndexedStack(
              index: _vendorTabIndex,
              children: const [
                _DashboardBody(),
                ScheduleScreen(),
                PayrollScreen(),
                MessagingScreen(),
                AiConversationsScreen(),
              ],
            )
          : const _StaticDashboardBody(),
    );
  }
}

class _StaticDashboardBody extends StatelessWidget {
  const _StaticDashboardBody();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          Text(
            l10n.homeGreeting('Yosbal'),
            style: textTheme.headlineSmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.homeSummary(DateTime.now()),
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.lightGray.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            Localizations.localeOf(context).languageCode == 'en'
                ? 'My projects'
                : l10n.homeMyProjects,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ProjectCard(
            name: 'Residencial Mirador',
            stage: l10n.homeStageStructure,
            progress: 0.72,
            accentColor: AppColors.primary,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  value: '8',
                  label: l10n.homeActiveProjects,
                  highlight: l10n.homeDeltaThisMonth(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  value: '14',
                  label: l10n.homeTasksToday,
                  highlight: l10n.homeCriticalCount(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const ProgressOverviewCard(
            progress: 0.68,
            completed: 24,
            inProgress: 14,
            pending: 7,
          ),
        ],
      ),
    );
  }
}

/// Dashboard principal ("Panel"), según la referencia de diseño:
/// saludo con avatar, métricas rápidas, anillo de avance global y lista de
/// proyectos con su progreso.
///
/// Tocar un proyecto abre el mapa de obras.
class _DashboardBody extends ConsumerWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCompany = ref.watch(selectedCompanyProvider);
    if (selectedCompany == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(AppRoutes.vendorSelectCompany);
      });
      return const _DashboardLoadingState();
    }

    final dashboard = ref.watch(
      vendorDashboardProvider(selectedCompany.subscriberId),
    );

    return dashboard.when(
      skipLoadingOnRefresh: true,
      data: (data) => _DashboardContent(
        dashboard: data,
        subscriberId: selectedCompany.subscriberId,
        fallbackCompanyName:
            selectedCompany.subscriber?.companyName ??
            AppLocalizations.of(context)!.vendorLinksCompanyFallback,
        onRefresh: () async {
          await Future.wait<void>([
            ref.refresh(
              vendorDashboardProvider(selectedCompany.subscriberId).future,
            ),
            ref.read(vendorContractsProvider.notifier).refresh(),
          ]);
        },
      ),
      loading: () => const _DashboardLoadingState(),
      error: (error, stack) => _DashboardErrorState(
        message: _dashboardErrorMessage(AppLocalizations.of(context)!, error),
        retryLabel: AppLocalizations.of(context)!.vendorLinksRetryButton,
        onRetry: () => ref.invalidate(
          vendorDashboardProvider(selectedCompany.subscriberId),
        ),
      ),
    );
  }
}

class _DashboardContent extends ConsumerStatefulWidget {
  const _DashboardContent({
    required this.dashboard,
    required this.subscriberId,
    required this.fallbackCompanyName,
    required this.onRefresh,
  });

  final VendorDashboard dashboard;
  final String subscriberId;
  final String fallbackCompanyName;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<_DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends ConsumerState<_DashboardContent> {
  static const _loadMoreThreshold = 240.0;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.maxScrollExtent - position.pixels > _loadMoreThreshold) return;

    ref.read(vendorContractsProvider.notifier).loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final sessionVendor = ref.watch(vendorAuthControllerProvider).value?.vendor;
    final vendorProfile = ref.watch(vendorProfileProvider).value;
    final contractsState = ref.watch(vendorContractsProvider);
    final dashboard = widget.dashboard;
    final companyName = dashboard.company.name.isNotEmpty
        ? dashboard.company.name
        : widget.fallbackCompanyName;
    final vendorName =
        vendorProfile?.displayName ??
        _vendorDisplayName(dashboard, sessionVendor?.businessName);
    final initials = _initials(vendorName);

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _HomeHeader(
                    greeting: l10n.homeGreeting(vendorName),
                    summary: l10n.homeSummary(DateTime.now()),
                    companyName: companyName,
                    initials: initials,
                    avatarUrl: vendorProfile?.avatarUrl ?? '',
                    avatarLabel: l10n.vendorProfileOpen,
                    onAvatarTap: () => context.push(AppRoutes.vendorProfile),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          value: '${dashboard.projects.active}',
                          label: l10n.homeActiveProjects,
                          highlight: dashboard.projects.newThisMonth > 0
                              ? l10n.homeDeltaThisMonth(
                                  dashboard.projects.newThisMonth,
                                )
                              : l10n.homeContractsTotal(
                                  dashboard.projects.total,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          value: '${dashboard.projects.pending}',
                          label: l10n.homePendingContracts,
                          highlight: dashboard.projects.rejected > 0
                              ? l10n.homeRejectedCount(
                                  dashboard.projects.rejected,
                                )
                              : l10n.homeContractsTotal(
                                  dashboard.projects.total,
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ProgressOverviewCard(
                    progress: dashboard.projects.progress,
                    completed: dashboard.projects.completed,
                    inProgress: dashboard.projects.active,
                    pending: dashboard.projects.pending,
                  ),
                  const SizedBox(height: 28),
                  Text(
                    l10n.homeMyProjects,
                    style: textTheme.titleMedium?.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                ]),
              ),
            ),
            ..._contractsSlivers(context, contractsState),
            const SliverPadding(padding: EdgeInsets.only(bottom: 110)),
          ],
        ),
      ),
    );
  }

  List<Widget> _contractsSlivers(
    BuildContext context,
    AsyncValue<VendorContractsState> contractsState,
  ) {
    final l10n = AppLocalizations.of(context)!;

    return contractsState.when(
      skipLoadingOnRefresh: true,
      data: (state) {
        if (state.contracts.isEmpty) {
          return [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: _EmptyProjectsState(message: l10n.dashboardNoProjects),
              ),
            ),
          ];
        }

        final itemCount =
            state.contracts.length +
            (state.hasMore || state.isLoadingMore ? 1 : 0);

        return [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (index >= state.contracts.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: state.isLoadingMore
                          ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            )
                          : Text(
                              l10n.dashboardLoadingMoreContracts,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: AppColors.lightGray.withValues(
                                      alpha: 0.72,
                                    ),
                                  ),
                            ),
                    ),
                  );
                }

                final contract = state.contracts[index];
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == state.contracts.length - 1 ? 0 : 12,
                  ),
                  child: DismissibleContractCard(
                    contract: contract,
                    onTap: () =>
                        context.push(AppRoutes.vendorContract(contract.id)),
                  ),
                );
              }, childCount: itemCount),
            ),
          ),
        ];
      },
      loading: () => [
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(child: HomeContractsListSkeleton()),
        ),
      ],
      error: (error, stack) => [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: _ContractsErrorState(
              message: _dashboardErrorMessage(l10n, error),
              retryLabel: l10n.vendorLinksRetryButton,
              onRetry: () => ref.invalidate(vendorContractsProvider),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContractsErrorState extends StatelessWidget {
  const _ContractsErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}

/// Header del dashboard: saludo, resumen con fecha y avatar con iniciales.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greeting,
    required this.summary,
    required this.companyName,
    required this.initials,
    required this.avatarUrl,
    required this.avatarLabel,
    required this.onAvatarTap,
  });

  final String greeting;
  final String summary;
  final String companyName;
  final String initials;
  final String avatarUrl;
  final String avatarLabel;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                summary,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.lightGray.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Text(
                    companyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.cyan,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Semantics(
          button: true,
          label: avatarLabel,
          child: GestureDetector(
            onTap: onAvatarTap,
            child: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primary,
              backgroundImage: avatarUrl.isNotEmpty
                  ? NetworkImage(avatarUrl)
                  : null,
              child: avatarUrl.isEmpty
                  ? Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardLoadingState extends StatelessWidget {
  const _DashboardLoadingState();

  @override
  Widget build(BuildContext context) {
    return const HomeDashboardSkeleton();
  }
}

class _DashboardErrorState extends StatelessWidget {
  const _DashboardErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.darkSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 42,
                    color: AppColors.cyan,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.lightGray,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(onPressed: onRetry, child: Text(retryLabel)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyProjectsState extends StatelessWidget {
  const _EmptyProjectsState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.lightGray),
      ),
    );
  }
}

String _dashboardErrorMessage(AppLocalizations l10n, Object error) {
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

String _vendorDisplayName(VendorDashboard dashboard, String? sessionName) {
  if (dashboard.vendor.name.isNotEmpty) return dashboard.vendor.name;
  if (sessionName != null && sessionName.isNotEmpty) return sessionName;
  if (dashboard.vendor.code.isNotEmpty) return dashboard.vendor.code;
  return 'Yosbal';
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return 'YS';
  if (parts.length == 1) {
    return parts.first.length <= 2
        ? parts.first.toUpperCase()
        : parts.first.substring(0, 2).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
