import 'package:flutter_test/flutter_test.dart';
import 'package:yosbaltech_app/features/vendor_dashboard/domain/vendor_dashboard_models.dart';

void main() {
  test('VendorDashboard.fromJson mapea el shape real de §6.1', () {
    final dashboard = VendorDashboard.fromJson({
      'company': {
        'id': 'clxsub001',
        'name': 'Acme',
        'logoUrl': 'https://cdn/logo.png',
      },
      'vendor': {
        'id': 'clxv001',
        'code': 'VND-A1B2C3',
        'name': 'Pinturas del Sur',
      },
      'projects': {
        'pending': 3,
        'active': 12,
        'completed': 5,
        'rejected': 1,
        'total': 21,
        'newThisMonth': 2,
      },
      'recentProjects': [
        {
          'id': 'clxc001',
          'number': 'C-000012',
          'name': 'Residencial Miraflores',
          'status': 'IN_PROGRESS',
          'startDate': '2026-05-01T00:00:00.000Z',
          'endDate': null,
          'totalServices': 4,
          'deliveredServices': 3,
          'progressPct': 75,
        },
        {
          'id': 'clxc002',
          'number': 'C-000013',
          'name': '',
          'status': 'PENDING_APPROVAL',
          'totalServices': 0,
          'deliveredServices': 0,
          'progressPct': 0,
        },
      ],
    });

    expect(dashboard.company.name, 'Acme');
    expect(dashboard.vendor.code, 'VND-A1B2C3');
    expect(dashboard.projects.pending, 3);
    expect(dashboard.projects.active, 12);
    expect(dashboard.projects.completed, 5);
    expect(dashboard.projects.rejected, 1);
    expect(dashboard.projects.total, 21);
    expect(dashboard.projects.newThisMonth, 2);
    // 5 / (3+12+5) ≈ 0.25
    expect(dashboard.projects.progress, closeTo(0.25, 0.001));
    expect(dashboard.recentProjects, hasLength(2));
    expect(dashboard.recentProjects.first.name, 'Residencial Miraflores');
    expect(dashboard.recentProjects.first.number, 'C-000012');
    expect(dashboard.recentProjects.first.status, 'IN_PROGRESS');
    expect(dashboard.recentProjects.first.totalServices, 4);
    expect(dashboard.recentProjects.first.deliveredServices, 3);
    expect(dashboard.recentProjects.first.progress, closeTo(0.75, 0.001));
    expect(dashboard.recentProjects.last.status, 'PENDING_APPROVAL');
  });

  test('DashboardProject acepta alias legacy totalTasks/completedTasks', () {
    final project = DashboardProject.fromJson({
      'id': 'c1',
      'number': 'C-1',
      'name': 'Legacy',
      'status': 'ACTIVE',
      'totalTasks': 10,
      'completedTasks': 4,
      'progressPct': 40,
    });

    expect(project.totalServices, 10);
    expect(project.deliveredServices, 4);
  });
}
