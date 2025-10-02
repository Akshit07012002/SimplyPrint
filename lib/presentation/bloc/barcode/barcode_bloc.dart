import 'package:flutter_bloc/flutter_bloc.dart';
import 'barcode_event.dart';
import 'barcode_state.dart';

// BLOC
class BarcodeBloc extends Bloc<BarcodeEvent, BarcodeState> {
  static const int _maxHistoryLength = 50;
  
  BarcodeBloc() : super(BarcodeInitial()) {
    on<StartScanning>(_onStartScanning);
    on<StopScanning>(_onStopScanning);
    on<PauseScanning>(_onPauseScanning);
    on<ResumeScanning>(_onResumeScanning);
    on<BarcodeDetected>(_onBarcodeDetected);
    on<ToggleFlashlight>(_onToggleFlashlight);
    on<SwitchCamera>(_onSwitchCamera);
    on<ResetScanner>(_onResetScanner);
    on<ValidateBarcode>(_onValidateBarcode);
  }

  void _onStartScanning(StartScanning event, Emitter<BarcodeState> emit) {
    emit(BarcodeScanning());
  }

  void _onStopScanning(StopScanning event, Emitter<BarcodeState> emit) {
    emit(BarcodeInitial());
  }

  void _onPauseScanning(PauseScanning event, Emitter<BarcodeState> emit) {
    final currentState = state;
    if (currentState is BarcodeScanning) {
      emit(BarcodeScanningPaused(
        isFlashlightOn: currentState.isFlashlightOn,
        isBackCamera: currentState.isBackCamera,
        scanHistory: currentState.scanHistory,
      ));
    }
  }

  void _onResumeScanning(ResumeScanning event, Emitter<BarcodeState> emit) {
    final currentState = state;
    if (currentState is BarcodeScanningPaused) {
      emit(BarcodeScanning(
        isFlashlightOn: currentState.isFlashlightOn,
        isBackCamera: currentState.isBackCamera,
        scanHistory: currentState.scanHistory,
      ));
    }
  }

  void _onBarcodeDetected(BarcodeDetected event, Emitter<BarcodeState> emit) {
    // Allow same barcode to be scanned multiple times until sticker is printed
    // Only prevent immediate duplicate scanning (within 2 seconds)
    final currentState = state;
    if (currentState is BarcodeDetectedState && 
        currentState.scannedBarcode.code == event.code) {
      final timeDiff = DateTime.now().difference(currentState.scannedBarcode.timestamp);
      if (timeDiff.inSeconds < 2) {
        return; // Prevent immediate duplicate scanning
      }
    }

    final scannedBarcode = ScannedBarcode(
      code: event.code,
      format: event.format,
      timestamp: event.timestamp,
      isValid: _validateAWBNumber(event.code),
    );

    // Add validation logic
    String? validationMessage;
    bool isValid = true;

    if (!_validateAWBNumber(event.code)) {
      isValid = false;
      validationMessage = 'Invalid AWB number format. Must be 10-15 digits.';
    }

    // Update scan history
    List<ScannedBarcode> updatedHistory = [];
    
    if (currentState is BarcodeScanning) {
      updatedHistory = [scannedBarcode, ...currentState.scanHistory];
    } else if (currentState is BarcodeScanningPaused) {
      updatedHistory = [scannedBarcode, ...currentState.scanHistory];
    } else {
      updatedHistory = [scannedBarcode];
    }

    // Keep only recent scans
    if (updatedHistory.length > _maxHistoryLength) {
      updatedHistory = updatedHistory.take(_maxHistoryLength).toList();
    }

    emit(BarcodeDetectedState(
      scannedBarcode: scannedBarcode.copyWith(isValid: isValid),
      isValid: isValid,
      validationMessage: validationMessage,
    ));

    // Don't auto-resume scanning to prevent duplicates
  }

  void _onToggleFlashlight(ToggleFlashlight event, Emitter<BarcodeState> emit) {
    final currentState = state;
    if (currentState is BarcodeScanning) {
      emit(currentState.copyWith(isFlashlightOn: !currentState.isFlashlightOn));
    } else if (currentState is BarcodeScanningPaused) {
      emit(BarcodeScanningPaused(
        isFlashlightOn: !currentState.isFlashlightOn,
        isBackCamera: currentState.isBackCamera,
        scanHistory: currentState.scanHistory,
      ));
    }
  }

  void _onSwitchCamera(SwitchCamera event, Emitter<BarcodeState> emit) {
    final currentState = state;
    if (currentState is BarcodeScanning) {
      emit(currentState.copyWith(isBackCamera: !currentState.isBackCamera));
    } else if (currentState is BarcodeScanningPaused) {
      emit(BarcodeScanningPaused(
        isFlashlightOn: currentState.isFlashlightOn,
        isBackCamera: !currentState.isBackCamera,
        scanHistory: currentState.scanHistory,
      ));
    }
  }

  void _onResetScanner(ResetScanner event, Emitter<BarcodeState> emit) {
    emit(BarcodeInitial());
  }

  void _onValidateBarcode(ValidateBarcode event, Emitter<BarcodeState> emit) {
    final isValid = _validateAWBNumber(event.code);
    
    if (!isValid) {
      emit(BarcodeError('Invalid barcode format for AWB number'));
    }
  }

  bool _validateAWBNumber(String code) {
    // AWB numbers are typically 10-15 digits
    final cleanCode = code.replaceAll(RegExp(r'[^0-9]'), '');
    return cleanCode.length >= 10 && cleanCode.length <= 15;
  }
}
