import 'package:buildzync_mobile_flutter/features/projects/data/repositories/project_draft_repository_impl.dart';
import 'package:buildzync_mobile_flutter/features/projects/domain/models/project_draft.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'new project sends only fields accepted by the draft endpoint',
    () async {
      Map<String, dynamic>? sent;
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method == 'GET') {
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 200,
                  data: options.path.endsWith('/attachments')
                      ? {'items': <Map<String, dynamic>>[]}
                      : {
                          'projectId': 'project_123',
                          'title': 'New home',
                          'district': 'Colombo',
                          'location': 'Colombo',
                          'projectType': 'Villa',
                          'status': 'DRAFT',
                        },
                ),
              );
              return;
            }
            sent = Map<String, dynamic>.from(options.data as Map);
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 201,
                data: {
                  'projectId': 'project_123',
                  'title': sent!['title'],
                  'district': sent!['district'],
                  'location': sent!['location'],
                  'projectType': sent!['projectType'],
                  'status': 'DRAFT',
                },
              ),
            );
          },
        ),
      );
      final repository = ProjectDraftRepositoryImpl(dio);
      final draft = ProjectDraft.createEmpty('draft_local').copyWith(
        title: 'New home',
        scopeDescription: 'Build a two-storey home',
      );

      final saved = await repository.saveDraft(draft);

      expect(sent!['projectType'], 'Villa');
      expect(
        sent!.keys,
        containsAll([
          'title',
          'district',
          'location',
          'projectType',
          'requestedHandoverMonths',
          'scopeDescription',
          'finishTier',
          'discloseBudget',
        ]),
      );
      expect(sent!.keys, hasLength(8));
      expect(saved.id, 'project_123');
      expect(saved.status, 'DRAFT');
      final reopened = await repository.getDraftById(saved.id);
      expect(reopened?.scopeDescription, 'Build a two-storey home');
      expect(reopened?.budgetMinorUnits, draft.budgetMinorUnits);
    },
  );
}
