import 'package:flutter_test/flutter_test.dart';
import 'package:buildzync_mobile_flutter/core/errors/problem_details.dart';

void main() {
  group('RFC 7807 ProblemDetails Parser Tests', () {
    test('parses full RFC 7807 JSON response correctly', () {
      final json = {
        'type': 'https://api.buildzync.com/errors/invalid-rfq',
        'title': 'Invalid Tender Request',
        'code': 'invalid-metadata',
        'status': 422,
        'detail': 'A competitive tender must invite between 2 and 3 contractors.',
        'instance': '/v1/owner/projects/proj-01/tenders',
        'traceId': 'trace-98765',
        'errors': {
          'contractorIds': ['Must contain 2 or 3 distinct contractor IDs'],
        },
      };

      final problem = ProblemDetails.fromJson(json);

      expect(problem.status, 422);
      expect(problem.title, 'Invalid Tender Request');
      expect(problem.code, 'invalid-metadata');
      expect(problem.detail, 'A competitive tender must invite between 2 and 3 contractors.');
      expect(problem.instance, '/v1/owner/projects/proj-01/tenders');
      expect(problem.traceId, 'trace-98765');
      expect(problem.errors.containsKey('contractorIds'), isTrue);
      expect(problem.errors['contractorIds']?.first, 'Must contain 2 or 3 distinct contractor IDs');
    });

    test('clientError factory initializes clean fallback model', () {
      final clientProblem = ProblemDetails.clientError(
        title: 'Connection Refused',
        detail: 'Failed to reach API endpoint.',
        status: 503,
      );

      expect(clientProblem.status, 503);
      expect(clientProblem.title, 'Connection Refused');
      expect(clientProblem.detail, 'Failed to reach API endpoint.');
      expect(clientProblem.errors.isEmpty, isTrue);
    });

    test('toJson produces expected structure', () {
      final problem = ProblemDetails(
        title: 'Unauthorized',
        status: 401,
        detail: 'Session token has expired.',
      );

      final map = problem.toJson();
      expect(map['title'], 'Unauthorized');
      expect(map['status'], 401);
      expect(map['detail'], 'Session token has expired.');
    });
  });
}
