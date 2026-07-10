import 'package:flutter_test/flutter_test.dart';
import 'package:yosbaltech_app/features/vendor_dashboard/domain/vendor_contract_models.dart';

void main() {
  test('VendorContractsPage.fromJson mapea contratos paginados del §6.2', () {
    final page = VendorContractsPage.fromJson({
      'data': [
        {
          'id': 'clxc001',
          'number': 'C-000012',
          'status': 'IN_PROGRESS',
          'notes': 'Obra residencial',
          'quote': {
            'number': 'Q-000045',
            'customer': {'name': 'Residencial Miraflores'},
          },
        },
      ],
      'meta': {'total': 21, 'page': 1, 'limit': 20, 'totalPages': 2},
    });

    expect(page.contracts, hasLength(1));
    expect(page.contracts.first.displayName, 'Residencial Miraflores');
    expect(page.contracts.first.number, 'C-000012');
    expect(page.page, 1);
    expect(page.totalPages, 2);
    expect(page.hasMore, isTrue);
  });

  test('VendorContractDetail.fromJson mapea servicios extra del §6.5', () {
    final detail = VendorContractDetail.fromJson({
      'id': 'detail_id',
      'status': 'IN_PROGRESS',
      'evidence': {
        'beforeImages': ['https://cdn/before.jpg'],
      },
      'extraServices': [
        {
          'extraServiceId': 'clxextra01',
          'description': 'Cambio de filtro adicional',
          'beforeImages': ['https://cdn/extra-before.jpg'],
          'afterImages': ['https://cdn/extra-after.jpg'],
          'price': 350,
          'updatedAt': '2026-07-09T18:30:00.000Z',
        },
      ],
    });

    expect(detail.extraServices, hasLength(1));
    expect(detail.extraServices.first.extraServiceId, 'clxextra01');
    expect(
      detail.extraServices.first.displayDescription,
      'Cambio de filtro adicional',
    );
    expect(detail.extraServices.first.beforeImages, [
      'https://cdn/extra-before.jpg',
    ]);
    expect(detail.extraServices.first.afterImages, [
      'https://cdn/extra-after.jpg',
    ]);
    expect(detail.extraServices.first.price, 350);
    expect(detail.extraServices.first.updatedAt, isNotNull);
  });

  test('VendorContractExtraService.toJson omite campos internos', () {
    final extra = VendorContractExtraService(
      extraServiceId: 'clxextra01',
      description: '  Limpieza profunda  ',
      beforeImages: const ['https://cdn/before.jpg'],
      price: 125.5,
      updatedAt: DateTime.utc(2026, 7, 9),
    );

    expect(extra.toJson(), {
      'extraServiceId': 'clxextra01',
      'description': 'Limpieza profunda',
      'beforeImages': ['https://cdn/before.jpg'],
      'afterImages': <String>[],
      'price': 125.5,
    });
  });

  test('VendorExtraServiceCatalogItem.fromJson acepta curPrice string', () {
    final item = VendorExtraServiceCatalogItem.fromJson({
      'id': 'clxextra01',
      'name': 'Cambio de filtro',
      'curPrice': '350',
    });

    expect(item.id, 'clxextra01');
    expect(item.name, 'Cambio de filtro');
    expect(item.curPrice, 350);
  });

  test('VendorContract.progress se calcula desde details cuando falta progressPct',
      () {
    final contract = VendorContract.fromJson({
      'id': 'clxc001',
      'number': 'C-000012',
      'status': 'IN_PROGRESS',
      'details': [
        {'id': 'd1', 'status': 'DELIVERED'},
        {'id': 'd2', 'status': 'DELIVERED'},
        {'id': 'd3', 'status': 'IN_PROGRESS'},
        {'id': 'd4', 'status': 'CANCELLED'},
      ],
    });

    expect(contract.progressPct, isNull);
    expect(contract.computedProgressPct, 67);
    expect(contract.progress, closeTo(0.67, 0.001));
  });

  test('VendorContract.sites agrupa servicios por propiedad', () {
    final contract = VendorContract.fromJson({
      'id': 'clxc001',
      'number': 'C-000012',
      'status': 'IN_PROGRESS',
      'quote': {
        'customer': {'id': 'cust1', 'name': 'Residencial Miraflores'},
      },
      'details': [
        {
          'id': 'd1',
          'status': 'PENDING',
          'product': {'id': 'p1', 'name': 'Limpieza'},
          'detailQuote': {
            'quoteHousing': {
              'id': 'h1',
              'address': 'Av. Reforma 123',
              'typeHousing': {'description': 'Departamento'},
            },
          },
        },
        {
          'id': 'd2',
          'status': 'IN_PROGRESS',
          'product': {'id': 'p2', 'name': 'Pintura'},
          'detailQuote': {
            'quoteHousing': {'id': 'h1', 'address': 'Av. Reforma 123'},
          },
        },
        {
          'id': 'd3',
          'status': 'DELIVERED',
          'product': {'id': 'p3', 'name': 'Sellado'},
          'detailQuote': {
            'quoteHousing': {'id': 'h2', 'address': 'Calle Sur 45'},
          },
        },
      ],
    });

    expect(contract.sites, hasLength(2));
    expect(contract.sites.first.title, 'Av. Reforma 123');
    expect(
      contract.sites.first.subtitle,
      'Residencial Miraflores · Departamento',
    );
    expect(contract.sites.first.pendingCount, 2);
    expect(contract.sites.first.totalCount, 2);
    expect(contract.sites.last.title, 'Calle Sur 45');
    expect(contract.sites.last.pendingCount, 0);
    expect(contract.sites.last.totalCount, 1);
    expect(contract.siteById('housing:h1')?.pendingDetails, hasLength(2));
  });

  group('VendorContractStatusTransitions', () {
    test('permite las transiciones del §6.3', () {
      expect(
        VendorContractStatusTransitions.forwardStatus('PENDING_APPROVAL'),
        'ACTIVE',
      );
      expect(
        VendorContractStatusTransitions.rejectStatus('PENDING_APPROVAL'),
        'CANCELLED',
      );
      expect(
        VendorContractStatusTransitions.forwardStatus('ACTIVE'),
        'IN_PROGRESS',
      );
      expect(
        VendorContractStatusTransitions.forwardStatus('IN_PROGRESS'),
        'COMPLETED',
      );
    });

    test('bloquea DRAFT y CANCELLED según §6.3', () {
      expect(VendorContractStatusTransitions.canChange('DRAFT'), isFalse);
      expect(VendorContractStatusTransitions.isDraft('DRAFT'), isTrue);
      expect(VendorContractStatusTransitions.forwardStatus('DRAFT'), isNull);
      expect(VendorContractStatusTransitions.rejectStatus('DRAFT'), isNull);

      expect(VendorContractStatusTransitions.canChange('CANCELLED'), isFalse);
      expect(VendorContractStatusTransitions.isRejected('CANCELLED'), isTrue);
      expect(
        VendorContractStatusTransitions.forwardStatus('CANCELLED'),
        isNull,
      );
      expect(VendorContractStatusTransitions.rejectStatus('ACTIVE'), isNull);
    });
  });

  group('VendorServiceStatusTransitions', () {
    test('documenta evidencia en contratos aceptados (§6.5, incluye COMPLETED)', () {
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('ACTIVE'),
        isTrue,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('IN_PROGRESS'),
        isTrue,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('ON_HOLD'),
        isTrue,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('COMPLETED'),
        isTrue,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('DONE'),
        isFalse,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('PENDING_APPROVAL'),
        isFalse,
      );
      expect(
        VendorServiceStatusTransitions.canDocumentEvidence('CANCELLED'),
        isFalse,
      );
    });

    test('bloquea precio en contratos completados o cancelados', () {
      expect(
        VendorServiceStatusTransitions.canEditPrice(
          contractStatus: 'COMPLETED',
          detailStatus: 'PENDING',
        ),
        isFalse,
      );
      expect(
        VendorServiceStatusTransitions.canEditPrice(
          contractStatus: 'IN_PROGRESS',
          detailStatus: 'PENDING',
        ),
        isTrue,
      );
    });
  });
}
