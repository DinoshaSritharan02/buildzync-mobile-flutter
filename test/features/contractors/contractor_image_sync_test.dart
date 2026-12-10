import 'package:buildzync_mobile_flutter/features/contractors/data/repositories/contractor_repository_impl.dart';
import 'package:buildzync_mobile_flutter/shared/widgets/safe_asset_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cover =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/e9sAAAAASUVORK5CYII=';

  test('mobile maps the web company cover and portfolio from public API', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final isDetail = options.path.endsWith('/org-1');
      handler.resolve(Response(
        requestOptions: options,
        data: isDetail
            ? {
                'contractor': {
                  'organisationId': 'org-1',
                  'tradingName': 'Builder',
                  'coverImageUrl': cover,
                },
                'portfolio': [
                  {
                    'id': 'p-1',
                    'title': 'Villa',
                    'completionYear': '2026',
                    'sizeDescription': '3,200 sq.ft',
                    'imageUrl': cover,
                  },
                ],
              }
            : {
                'items': [
                  {
                    'organisationId': 'org-1',
                    'tradingName': 'Builder',
                    'coverImageUrl': cover,
                  },
                ],
              },
      ));
    }));
    final repository = ContractorRepositoryImpl(dio);
    final directory = await repository.getContractors();
    expect(directory.single.logoAsset, cover);
    final profile = await repository.getContractorById('org-1');
    expect(profile?.coverAsset, cover);
    expect(profile?.portfolio.single.photoAsset, cover);
    expect(profile?.portfolio.single.sizeSqFt, 3200);
  });

  testWidgets('mobile renders a web-uploaded data image', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: SafeAssetImage(assetPath: cover, width: 48, height: 48)),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.apartment_rounded), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
