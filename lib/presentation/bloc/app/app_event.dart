import 'package:equatable/equatable.dart';

abstract class AppEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class AppStarted extends AppEvent {}

class AppThemeChanged extends AppEvent {
  final bool isDarkMode;
  AppThemeChanged(this.isDarkMode);
  @override
  List<Object?> get props => [isDarkMode];
}

class AppLanguageChanged extends AppEvent {
  final String languageCode;
  AppLanguageChanged(this.languageCode);
  @override
  List<Object?> get props => [languageCode];
}
