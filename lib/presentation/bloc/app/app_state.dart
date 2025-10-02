import 'package:equatable/equatable.dart';

abstract class AppState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AppInitial extends AppState {}

class AppReady extends AppState {
  final bool isDarkMode;
  final String languageCode;
  final String version;

  AppReady({
    required this.isDarkMode,
    required this.languageCode,
    required this.version,
  });

  AppReady copyWith({
    bool? isDarkMode,
    String? languageCode,
    String? version,
  }) {
    return AppReady(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      languageCode: languageCode ?? this.languageCode,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [isDarkMode, languageCode, version];
}
