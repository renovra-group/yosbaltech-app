import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/skeleton_box.dart';

/// Skeleton del dashboard vendor: replica header, métricas, anillo de avance
/// y tarjetas de contrato mientras carga [vendorDashboardProvider].
class HomeDashboardSkeleton extends StatelessWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonScope(
      child: SafeArea(
        bottom: false,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: const [
            _HeaderSkeleton(),
            SizedBox(height: 24),
            _StatsRowSkeleton(),
            SizedBox(height: 16),
            _ProgressCardSkeleton(),
            SizedBox(height: 28),
            SkeletonBox(width: 140, height: 18, borderRadius: 6),
            SizedBox(height: 12),
            _ContractCardSkeleton(),
            SizedBox(height: 12),
            _ContractCardSkeleton(),
          ],
        ),
      ),
    );
  }
}

/// Skeleton compacto solo para la lista de contratos (dashboard ya cargado).
class HomeContractsListSkeleton extends StatelessWidget {
  const HomeContractsListSkeleton({super.key, this.count = 2});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SkeletonScope(
      child: Column(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const _ContractCardSkeleton(),
          ],
        ],
      ),
    );
  }
}

class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 180, height: 28, borderRadius: 8),
              SizedBox(height: 10),
              SkeletonBox(width: 210, height: 14, borderRadius: 6),
              SizedBox(height: 10),
              SkeletonBox(width: 110, height: 26, borderRadius: 999),
            ],
          ),
        ),
        SizedBox(width: 16),
        SkeletonBox(width: 44, height: 44, shape: BoxShape.circle),
      ],
    );
  }
}

class _StatsRowSkeleton extends StatelessWidget {
  const _StatsRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: _StatCardSkeleton()),
        SizedBox(width: 12),
        Expanded(child: _StatCardSkeleton()),
      ],
    );
  }
}

class _StatCardSkeleton extends StatelessWidget {
  const _StatCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 36, height: 28, borderRadius: 8),
          SizedBox(height: 10),
          SkeletonBox(width: 120, height: 12, borderRadius: 6),
          SizedBox(height: 8),
          SkeletonBox(width: 80, height: 12, borderRadius: 6),
        ],
      ),
    );
  }
}

class _ProgressCardSkeleton extends StatelessWidget {
  const _ProgressCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.darkSurface,
            AppColors.primary.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: const Row(
        children: [
          SkeletonBox(width: 110, height: 110, shape: BoxShape.circle),
          SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                _LegendRowSkeleton(),
                SizedBox(height: 14),
                _LegendRowSkeleton(),
                SizedBox(height: 14),
                _LegendRowSkeleton(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRowSkeleton extends StatelessWidget {
  const _LegendRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonBox(width: 8, height: 8, shape: BoxShape.circle),
        SizedBox(width: 10),
        Expanded(child: SkeletonBox(height: 14, borderRadius: 6)),
        SizedBox(width: 12),
        SkeletonBox(width: 24, height: 14, borderRadius: 6),
      ],
    );
  }
}

class _ContractCardSkeleton extends StatelessWidget {
  const _ContractCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: AppColors.white.withValues(alpha: 0.1)),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SkeletonBox(width: 36, height: 36, borderRadius: 10),
                        SizedBox(width: 10),
                        Expanded(
                          child: SkeletonBox(height: 14, borderRadius: 6),
                        ),
                        SizedBox(width: 10),
                        SkeletonBox(width: 78, height: 24, borderRadius: 999),
                      ],
                    ),
                    SizedBox(height: 14),
                    SkeletonBox(width: 200, height: 18, borderRadius: 6),
                    SizedBox(height: 12),
                    SkeletonBox(width: 160, height: 12, borderRadius: 6),
                    SizedBox(height: 8),
                    SkeletonBox(width: 180, height: 12, borderRadius: 6),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(
                                width: 48,
                                height: 10,
                                borderRadius: 4,
                              ),
                              SizedBox(height: 8),
                              SkeletonBox(
                                width: 72,
                                height: 16,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(
                                width: 56,
                                height: 10,
                                borderRadius: 4,
                              ),
                              SizedBox(height: 8),
                              SkeletonBox(
                                width: 100,
                                height: 16,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        SkeletonBox(
                          width: 36,
                          height: 36,
                          shape: BoxShape.circle,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(
                                width: 120,
                                height: 12,
                                borderRadius: 6,
                              ),
                              SizedBox(height: 6),
                              SkeletonBox(
                                width: 90,
                                height: 10,
                                borderRadius: 4,
                              ),
                            ],
                          ),
                        ),
                        SkeletonBox(width: 18, height: 18, borderRadius: 4),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
