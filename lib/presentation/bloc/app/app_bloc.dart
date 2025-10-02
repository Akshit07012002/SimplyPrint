import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_event.dart';
import 'app_state.dart';

class AppBloc extends Bloc<AppEvent, AppState> {
  AppBloc() : super(AppInitial()) {
    on<AppStarted>(_onAppStarted);
    on<AppThemeChanged>(_onThemeChanged);
    on<AppLanguageChanged>(_onLanguageChanged);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AppState> emit) async {
    // Load app settings
    emit(AppReady(
      isDarkMode: false,
      languageCode: 'en',
      version: '1.0.0',
    ));
  }

  void _onThemeChanged(AppThemeChanged event, Emitter<AppState> emit) {
    final currentState = state;
    if (currentState is AppReady) {
      emit(currentState.copyWith(isDarkMode: event.isDarkMode));
    }
  }

  void _onLanguageChanged(AppLanguageChanged event, Emitter<AppState> emit) {
    final currentState = state;
    if (currentState is AppReady) {
      emit(currentState.copyWith(languageCode: event.languageCode));
    }
  }
}