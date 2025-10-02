import 'package:equatable/equatable.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

// EVENTS
abstract class BarcodeEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class StartScanning extends BarcodeEvent {}

class StopScanning extends BarcodeEvent {}

class PauseScanning extends BarcodeEvent {}

class ResumeScanning extends BarcodeEvent {}

class BarcodeDetected extends BarcodeEvent {
  final String code;
  final BarcodeFormat format;
  final DateTime timestamp;

  BarcodeDetected({
    required this.code,
    required this.format,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  List<Object?> get props => [code, format, timestamp];
}

class ToggleFlashlight extends BarcodeEvent {}

class SwitchCamera extends BarcodeEvent {}

class ResetScanner extends BarcodeEvent {}

class ValidateBarcode extends BarcodeEvent {
  final String code;
  ValidateBarcode(this.code);
  
  @override
  List<Object?> get props => [code];
}
