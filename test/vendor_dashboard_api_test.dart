import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yosbaltech_app/features/vendor_dashboard/data/vendor_dashboard_api.dart';
import 'package:yosbaltech_app/features/vendor_dashboard/domain/vendor_contract_models.dart';

void main() {
  test('getExtraServices mapea el catálogo activo del vendor', () async {
    final api = VendorDashboardApi(
      baseUrl: 'https://api.test',
      client: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.test/vendor/tenants/sub_1/extra-services',
        );
        expect(request.headers['Authorization'], 'Bearer token');
        return http.Response(
          jsonEncode([
            {'id': 'extra_1', 'name': 'Filtro', 'curPrice': '350'},
          ]),
          200,
        );
      }),
    );

    final catalog = await api.getExtraServices(
      accessToken: 'token',
      subscriberId: 'sub_1',
    );

    expect(catalog, hasLength(1));
    expect(catalog.first.id, 'extra_1');
    expect(catalog.first.curPrice, 350);
  });

  test(
    'updateDetailEvidence envía extraServices como arreglo completo',
    () async {
      late Map<String, dynamic> body;
      final api = VendorDashboardApi(
        baseUrl: 'https://api.test',
        client: MockClient((request) async {
          body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(request.method, 'PATCH');
          expect(
            request.url.toString(),
            'https://api.test/vendor/tenants/sub_1/contracts/contract_1/details/detail_1/evidence',
          );
          return http.Response(
            jsonEncode({
              'id': 'contract_1',
              'number': 'C-1',
              'status': 'IN_PROGRESS',
              'details': [
                {
                  'id': 'detail_1',
                  'status': 'IN_PROGRESS',
                  'extraServices': body['extraServices'],
                },
              ],
            }),
            200,
          );
        }),
      );

      final updated = await api.updateDetailEvidence(
        accessToken: 'token',
        subscriberId: 'sub_1',
        contractId: 'contract_1',
        detailId: 'detail_1',
        extraServices: const [
          VendorContractExtraService(
            extraServiceId: 'extra_1',
            description: 'Filtro cocina',
            beforeImages: ['https://cdn/before.jpg'],
            afterImages: ['https://cdn/after.jpg'],
            price: 350,
          ),
        ],
      );

      expect(body.keys, ['extraServices']);
      expect(body['extraServices'], [
        {
          'extraServiceId': 'extra_1',
          'description': 'Filtro cocina',
          'beforeImages': ['https://cdn/before.jpg'],
          'afterImages': ['https://cdn/after.jpg'],
          'price': 350,
        },
      ]);
      expect(
        updated.details.single.extraServices.single.extraServiceId,
        'extra_1',
      );
    },
  );
}
