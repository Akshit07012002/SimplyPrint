import 'package:equatable/equatable.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

// STATES
abstract class BarcodeState extends Equatable {
  @override
  List<Object?> get props => [];
}

class BarcodeInitial extends BarcodeState {}

class BarcodePermissionDenied extends BarcodeState {}

class BarcodeScanning extends BarcodeState {
  final bool isFlashlightOn;
  final bool isBackCamera;
  final List<ScannedBarcode> scanHistory;

  BarcodeScanning({
    this.isFlashlightOn = false,
    this.isBackCamera = true,
    this.scanHistory = const [],
  });

  BarcodeScanning copyWith({
    bool? isFlashlightOn,
    bool? isBackCamera,
    List<ScannedBarcode>? scanHistory,
  }) {
    return BarcodeScanning(
      isFlashlightOn: isFlashlightOn ?? this.isFlashlightOn,
      isBackCamera: isBackCamera ?? this.isBackCamera,
      scanHistory: scanHistory ?? this.scanHistory,
    );
  }

  @override
  List<Object?> get props => [isFlashlightOn, isBackCamera, scanHistory];
}

class BarcodeScanningPaused extends BarcodeState {
  final bool isFlashlightOn;
  final bool isBackCamera;
  final List<ScannedBarcode> scanHistory;

  BarcodeScanningPaused({
    this.isFlashlightOn = false,
    this.isBackCamera = true,
    this.scanHistory = const [],
  });

  @override
  List<Object?> get props => [isFlashlightOn, isBackCamera, scanHistory];
}

class BarcodeDetectedState extends BarcodeState {
  final ScannedBarcode scannedBarcode;
  final bool isValid;
  final String? validationMessage;

  BarcodeDetectedState({
    required this.scannedBarcode,
    this.isValid = true,
    this.validationMessage,
  });

  @override
  List<Object?> get props => [scannedBarcode, isValid, validationMessage];
}

class BarcodeError extends BarcodeState {
  final String message;
  final String? errorCode;

  BarcodeError(this.message, {this.errorCode});

  @override
  List<Object?> get props => [message, errorCode];
}

// MODELS
class ScannedBarcode extends Equatable {
  final String code;
  final BarcodeFormat format;
  final DateTime timestamp;
  final bool isValid;

  const ScannedBarcode({
    required this.code,
    required this.format,
    required this.timestamp,
    this.isValid = true,
  });

  ScannedBarcode copyWith({
    String? code,
    BarcodeFormat? format,
    DateTime? timestamp,
    bool? isValid,
  }) {
    return ScannedBarcode(
      code: code ?? this.code,
      format: format ?? this.format,
      timestamp: timestamp ?? this.timestamp,
      isValid: isValid ?? this.isValid,
    );
  }

  @override
  List<Object?> get props => [code, format, timestamp, isValid];
}
