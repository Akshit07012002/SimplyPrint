import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import 'sticker_event.dart';
import 'sticker_state.dart';
import '../../../data/repositories/sticker_repository.dart';
import '../../../data/models/sticker_data.dart';

// ADVANCED BLOC
class StickerBloc extends Bloc<StickerEvent, StickerState> {
  final StickerRepository _repository;
  
  StickerBloc({
    required StickerRepository repository,
  })  : _repository = repository,
        super(StickerInitial()) {
    
    on<StickerFormInitialized>(_onFormInitialized);
    on<AwbNumberChanged>(_onAwbNumberChanged);
    on<AwbNumberScanned>(_onAwbNumberScanned);
    on<FromLocationChanged>(_onFromLocationChanged);
    on<ToLocationChanged>(_onToLocationChanged);
    on<WeightChanged>(_onWeightChanged);
    on<ItemCountChanged>(_onItemCountChanged);
    on<GenerateStickerNumber>(_onGenerateStickerNumber);
    on<ValidateForm>(_onValidateForm);
    on<SubmitForm>(_onSubmitForm);
    on<ResetForm>(_onResetForm);
    on<LoadRecentStickers>(_onLoadRecentStickers);
  }

  Future<void> _onFormInitialized(
    StickerFormInitialized event,
    Emitter<StickerState> emit,
  ) async {
    emit(StickerLoading());
    
    try {
      final recentStickers = await _repository.getRecentStickers(limit: 5);
      final stickerNumbers = await _repository.generateStickerNumbers(1);
      
      emit(StickerFormReady(
        fromLocation: 'BHIWANDI - 421302', // Set default FROM location
        stickerNumbers: stickerNumbers,
        recentStickers: recentStickers,
      ));
    } catch (e) {
      debugPrint('Error in form initialization: $e');
      emit(StickerError('Failed to initialize form: $e'));
    }
  }

  void _onAwbNumberChanged(
    AwbNumberChanged event,
    Emitter<StickerState> emit,
  ) {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = Map<String, String?>.from(currentState.fieldErrors);
      
      // Validate AWB number
      if (event.awbNumber.isEmpty) {
        errors['awbNumber'] = 'AWB Number is required';
      } else if (event.awbNumber.length < 10) {
        errors['awbNumber'] = 'AWB Number must be at least 10 characters';
      } else if (!RegExp(r'^[0-9]+$').hasMatch(event.awbNumber)) {
        errors['awbNumber'] = 'AWB Number must contain only numbers';
      } else {
        errors.remove('awbNumber');
      }

      emit(currentState.copyWith(
        awbNumber: event.awbNumber,
        fieldErrors: errors,
        isValid: _isFormValid(currentState.copyWith(
          awbNumber: event.awbNumber,
          fieldErrors: errors,
        )),
      ));
    }
  }

  void _onAwbNumberScanned(
    AwbNumberScanned event,
    Emitter<StickerState> emit,
  ) {
    // Clean scanned code (remove any non-numeric characters)
    final cleanedCode = event.scannedCode.replaceAll(RegExp(r'[^0-9]'), '');
    add(AwbNumberChanged(cleanedCode));
    
    // Emit success message
    emit(StickerSuccess('Barcode scanned successfully'));
  }

  void _onFromLocationChanged(
    FromLocationChanged event,
    Emitter<StickerState> emit,
  ) {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = Map<String, String?>.from(currentState.fieldErrors);
      
      if (event.fromLocation.isEmpty) {
        errors['fromLocation'] = 'From location is required';
      } else if (event.fromLocation.length < 3) {
        errors['fromLocation'] = 'From location must be at least 3 characters';
      } else {
        errors.remove('fromLocation');
      }

      emit(currentState.copyWith(
        fromLocation: event.fromLocation,
        fieldErrors: errors,
        isValid: _isFormValid(currentState.copyWith(
          fromLocation: event.fromLocation,
          fieldErrors: errors,
        )),
      ));
    }
  }

  void _onToLocationChanged(
    ToLocationChanged event,
    Emitter<StickerState> emit,
  ) {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = Map<String, String?>.from(currentState.fieldErrors);
      errors.remove('toLocation');

      emit(currentState.copyWith(
        toLocation: event.toLocation,
        fieldErrors: errors,
        isValid: _isFormValid(currentState.copyWith(
          toLocation: event.toLocation,
          fieldErrors: errors,
        )),
      ));
    }
  }

  void _onWeightChanged(
    WeightChanged event,
    Emitter<StickerState> emit,
  ) {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = Map<String, String?>.from(currentState.fieldErrors);
      
      if (event.weight <= 0) {
        errors['weight'] = 'Weight must be greater than 0';
      } else if (event.weight > 1000) {
        errors['weight'] = 'Weight cannot exceed 1000kg';
      } else {
        errors.remove('weight');
      }

      emit(currentState.copyWith(
        weight: event.weight,
        fieldErrors: errors,
        isValid: _isFormValid(currentState.copyWith(
          weight: event.weight,
          fieldErrors: errors,
        )),
      ));
    }
  }

  Future<void> _onItemCountChanged(
    ItemCountChanged event,
    Emitter<StickerState> emit,
  ) async {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = Map<String, String?>.from(currentState.fieldErrors);
      
      if (event.itemCount <= 0) {
        errors['itemCount'] = 'Item count must be at least 1';
      } else if (event.itemCount > 100) {
        errors['itemCount'] = 'Item count cannot exceed 100';
      } else {
        errors.remove('itemCount');
      }

      // Generate new sticker numbers for the item count
      List<String> newStickerNumbers = [];
      try {
        newStickerNumbers = await _repository.generateStickerNumbers(event.itemCount);
      } catch (e) {
        emit(StickerError('Failed to generate sticker numbers: $e'));
        return;
      }

      emit(currentState.copyWith(
        itemCount: event.itemCount,
        stickerNumbers: newStickerNumbers,
        fieldErrors: errors,
        isValid: _isFormValid(currentState.copyWith(
          itemCount: event.itemCount,
          stickerNumbers: newStickerNumbers,
          fieldErrors: errors,
        )),
      ));
    }
  }

  Future<void> _onGenerateStickerNumber(
    GenerateStickerNumber event,
    Emitter<StickerState> emit,
  ) async {
    final currentState = state;
    if (currentState is StickerFormReady) {
      try {
        final newStickerNumbers = await _repository.generateStickerNumbers(currentState.itemCount);
        emit(currentState.copyWith(stickerNumbers: newStickerNumbers));
      } catch (e) {
        emit(StickerError('Failed to generate sticker numbers: $e'));
      }
    }
  }

  void _onValidateForm(
    ValidateForm event,
    Emitter<StickerState> emit,
  ) {
    final currentState = state;
    if (currentState is StickerFormReady) {
      final errors = <String, String?>{};
      
      // Validate all fields
      if (currentState.awbNumber.isEmpty) {
        errors['awbNumber'] = 'AWB Number is required';
      }
      if (currentState.fromLocation.isEmpty) {
        errors['fromLocation'] = 'From location is required';
      }
      if (currentState.toLocation == null) {
        errors['toLocation'] = 'To location is required';
      }
      if (currentState.weight <= 0) {
        errors['weight'] = 'Weight must be greater than 0';
      }

      emit(currentState.copyWith(
        fieldErrors: errors,
        isValid: errors.isEmpty,
      ));
    }
  }

  Future<void> _onSubmitForm(
    SubmitForm event,
    Emitter<StickerState> emit,
  ) async {
    final currentState = state;
    if (currentState is StickerFormReady && currentState.isValid) {
      emit(currentState.copyWith(isSubmitting: true));
      
      try {
        final stickers = await _generateStickerSeries(currentState);
        
        // Reserve the sticker numbers now that they're being "printed"
        await _repository.reserveStickerNumbers(currentState.stickerNumbers);
        
        // Save to repository
        for (final sticker in stickers) {
          await _repository.saveStickerData(sticker);
        }
        
        emit(StickerFormSubmitted(stickers));
      } catch (e) {
        emit(StickerError('Failed to generate stickers: $e'));
      }
    } else {
      add(ValidateForm());
    }
  }

  void _onResetForm(
    ResetForm event,
    Emitter<StickerState> emit,
  ) {
    add(StickerFormInitialized());
  }

  Future<void> _onLoadRecentStickers(
    LoadRecentStickers event,
    Emitter<StickerState> emit,
  ) async {
    final currentState = state;
    if (currentState is StickerFormReady) {
      try {
        final recentStickers = await _repository.getRecentStickers();
        emit(currentState.copyWith(recentStickers: recentStickers));
      } catch (e) {
        emit(StickerError('Failed to load recent stickers: $e'));
      }
    }
  }

  bool _isFormValid(StickerFormReady state) {
    return state.fieldErrors.isEmpty &&
           state.awbNumber.isNotEmpty &&
           state.fromLocation.isNotEmpty &&
           state.toLocation != null &&
           state.weight > 0 &&
           state.stickerNumbers.isNotEmpty &&
           state.stickerNumbers.length == state.itemCount;
  }

  Future<List<StickerData>> _generateStickerSeries(StickerFormReady state) async {
    final stickers = <StickerData>[];

    for (int i = 0; i < state.itemCount; i++) {
      // Extract area name from FROM location (remove pincode part)
      String fromAreaName = state.fromLocation;
      if (fromAreaName.contains(' - ')) {
        fromAreaName = fromAreaName.split(' - ')[0]; // Get only the area name part
      }

      final sticker = StickerData(
        awbNumber: state.awbNumber,
        fromLocation: fromAreaName, // Use only area name
        toLocation: state.toLocation!.area, // Use only area name, not displayName
        weight: state.weight,
        stickerNumber: state.stickerNumbers[i],
        itemCount: state.itemCount,
        currentItem: i + 1,
        createdAt: DateTime.now(),
      );
      
      stickers.add(sticker);
    }

    return stickers;
  }
}
