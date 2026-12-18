import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/dev_session_repository.dart';
import '../domain/dev_session.dart';

class DevSessionsState {
  const DevSessionsState({
    this.isLoading = false,
    this.sessions = const [],
    this.error,
  });

  final bool isLoading;
  final List<DevSession> sessions;
  final Object? error;
}

class DevSessionsCubit extends Cubit<DevSessionsState> {
  DevSessionsCubit(this._repository) : super(const DevSessionsState());

  final DevSessionRepository _repository;

  Future<void> load() async {
    emit(const DevSessionsState(isLoading: true));
    try {
      emit(DevSessionsState(sessions: await _repository.fetchSessions()));
    } on DioException catch (error) {
      emit(DevSessionsState(error: error));
    } on FormatException catch (error) {
      emit(DevSessionsState(error: error));
    }
  }
}
