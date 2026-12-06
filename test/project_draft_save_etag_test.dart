import 'package:buildzync_mobile_flutter/features/projects/data/repositories/project_draft_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes proxy weak ETag W/"1" so subsequent saveDraft sends strong If-Match "1"', () async {
    final seenIfMatchHeaders = <String?>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.method == 'POST' && options.path == '/v1/owner/projects') {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 201,
                headers: Headers.fromMap({
                  'etag': ['W/"1"'],
                }),
                data: {
                  'projectId': 'prj_test_1',
                  'title': options.data['title'],
                  'district': options.data['district'],
                  'location': options.data['location'],
                  'projectType': options.data['projectType'],
                  'status': 'Draft',
                  'rowVersion': '1',
                },
              ),
            );
          }
          if (options.method == 'PATCH' && options.path == '/v1/owner/projects/prj_test_1') {
            seenIfMatchHeaders.add(options.headers['If-Match']?.toString());
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                headers: Headers.fromMap({
                  'etag': ['W/"2"'],
                }),
                data: {
                  'projectId': 'prj_test_1',
                  'title': options.data['title'],
                  'district': options.data['district'],
                  'location': options.data['location'],
                  'projectType': options.data['projectType'],
                  'status': 'Draft',
                  'rowVersion': '2',
                },
              ),
            );
          }
          return handler.reject(DioException(requestOptions: options));
        },
      ),
    );

    final repo = ProjectDraftRepositoryImpl(dio, ownerId: 'usr_owner_1');
    final initial = ProjectDraft.createEmpty('new').copyWith(
      title: 'Jaffna Modern Villa',
      district: 'Jaffna',
      detailedLocation: 'Nallur Road, Jaffna',
      scopeDescription: 'Two storey modern concrete residence',
    );

    final created = await repo.saveDraft(initial);
    expect(created.id, 'prj_test_1');
    expect(created.rowVersion, '1');

    final updated = await repo.saveDraft(created.copyWith(budgetMinorUnits: 185000000));
    expect(seenIfMatchHeaders, ['"1"']);
    expect(updated.rowVersion, '2');
  });

  test('retries PATCH with fresh rowVersion after 412 Precondition Failed', () async {
    final seenIfMatchHeaders = <String?>[];
    var patchAttempt = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.method == 'PATCH' && options.path == '/v1/owner/projects/prj_stale_1') {
            patchAttempt++;
            seenIfMatchHeaders.add(options.headers['If-Match']?.toString());
            if (patchAttempt == 1) {
              return handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(
                    requestOptions: options,
                    statusCode: 412,
                    data: {'code': 'stale-version', 'title': 'Precondition Failed'},
                  ),
                  type: DioExceptionType.badResponse,
                ),
              );
            }
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'projectId': 'prj_stale_1',
                  'title': options.data['title'],
                  'district': options.data['district'],
                  'location': options.data['location'],
                  'projectType': options.data['projectType'],
                  'status': 'Draft',
                  'rowVersion': '4',
                },
              ),
            );
          }
          if (options.method == 'GET' && options.path == '/v1/owner/projects/prj_stale_1') {
            return handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                headers: Headers.fromMap({
                  'etag': ['W/"3"'],
                }),
                data: {
                  'projectId': 'prj_stale_1',
                  'title': 'Old Title',
                  'district': 'Colombo',
                  'location': 'Colombo 07',
                  'projectType': 'Residential',
                  'status': 'Draft',
                  'rowVersion': '3',
                },
              ),
            );
          }
          return handler.reject(DioException(requestOptions: options));
        },
      ),
    );

    final repo = ProjectDraftRepositoryImpl(dio, ownerId: 'usr_owner_1');
    final staleDraft = ProjectDraft.createEmpty('prj_stale_1').copyWith(
      title: 'Updated Villa',
      district: 'Colombo',
      detailedLocation: 'Colombo 07',
      rowVersion: '1',
    );

    final saved = await repo.saveDraft(staleDraft);
    expect(seenIfMatchHeaders, ['"1"', '"3"']);
    expect(saved.rowVersion, '4');
  });
}
