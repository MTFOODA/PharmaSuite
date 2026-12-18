import 'package:dio/dio.dart';

import '../domain/dev_session.dart';

abstract interface class DevSessionRepository {
  Future<List<DevSession>> fetchSessions();
}

class HttpDevSessionRepository implements DevSessionRepository {
  const HttpDevSessionRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<DevSession>> fetchSessions() async {
    final response = await _dio.post<List<dynamic>>('/v1/dev/sessions');
    final data = response.data;
    if (data == null) {
      throw const FormatException('Development session response was empty');
    }
    return data
        .map(
          (item) => DevSession.fromJson(Map<String, Object?>.from(item as Map)),
        )
        .toList(growable: false);
  }
}
