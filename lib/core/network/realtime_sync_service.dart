import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';

class RealtimeSyncEvent {
  final String topic;
  final String? projectId;

  const RealtimeSyncEvent({required this.topic, this.projectId});
}

/// Shared Server-Sent Events (SSE) client for instant state-managed sync on Flutter.
/// Connects lazily when listeners subscribe and auto-reconnects on transient drops.
class RealtimeSyncService {
  final Dio _dio;
  final StreamController<RealtimeSyncEvent> _controller =
      StreamController<RealtimeSyncEvent>.broadcast();
  CancelToken? _cancelToken;
  bool _running = false;
  bool _disposed = false;
  bool _connected = false;

  RealtimeSyncService(this._dio);

  bool get isConnected => _connected;

  Stream<RealtimeSyncEvent> get events {
    _ensureStarted();
    return _controller.stream;
  }

  void _ensureStarted() {
    if (_running || _disposed) return;
    _running = true;
    unawaited(_connectLoop());
  }

  Future<void> _connectLoop() async {
    while (!_disposed) {
      if (!_controller.hasListener) {
        await Future<void>.delayed(const Duration(seconds: 2));
        continue;
      }

      _cancelToken = CancelToken();
      try {
        final response = await _dio.get<ResponseBody>(
          '/v1/realtime/events',
          cancelToken: _cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            headers: const {
              'Accept': 'text/event-stream',
              'Cache-Control': 'no-cache',
            },
            receiveTimeout: Duration.zero,
          ),
        );

        final stream = response.data?.stream;
        if (stream != null) {
          _connected = true;
          final buffer = StringBuffer();
          await for (final chunk in stream) {
            if (_disposed) break;
            buffer.write(utf8.decode(chunk, allowMalformed: true));
            final raw = buffer.toString();
            final lines = raw.split('\n');
            buffer.clear();
            if (!raw.endsWith('\n')) {
              buffer.write(lines.removeLast());
            }
            for (final line in lines) {
              final trimmed = line.trim();
              if (!trimmed.startsWith('data:')) continue;
              final jsonStr = trimmed.substring(5).trim();
              if (jsonStr.isEmpty) continue;
              try {
                final decoded = jsonDecode(jsonStr);
                if (decoded is Map<String, dynamic>) {
                  final topic = (decoded['topic']?.toString() ?? '').toLowerCase();
                  final projectId = decoded['projectId']?.toString();
                  if (topic.isNotEmpty && !_controller.isClosed) {
                    _controller.add(
                      RealtimeSyncEvent(topic: topic, projectId: projectId),
                    );
                  }
                }
              } catch (_) {
                // Ignore non-JSON SSE lines
              }
            }
          }
        }
      } catch (_) {
        // Silent auto-reconnect on network drop or 401 while signed out
      } finally {
        _connected = false;
      }

      if (!_disposed) {
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  void dispose() {
    _disposed = true;
    _connected = false;
    _cancelToken?.cancel();
    _controller.close();
  }
}

final realtimeSyncServiceProvider = Provider<RealtimeSyncService>((ref) {
  final dio = ref.watch(dioProvider);
  final service = RealtimeSyncService(dio);
  ref.onDispose(service.dispose);
  return service;
});
