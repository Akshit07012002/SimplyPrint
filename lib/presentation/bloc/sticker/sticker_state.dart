import 'package:equatable/equatable.dart';
import '../../../data/models/location_data.dart';
import '../../../data/models/sticker_data.dart';

// STATES
abstract class StickerState extends Equatable {
  @override
  List<Object?> get props => [];
}

class StickerInitial extends StickerState {}

class StickerLoading extends StickerState {}

class StickerFormReady extends StickerState {
  final String awbNumber;
  final String fromLocation;
  final LocationData? toLocation;
  final double weight;
  final int itemCount;
  final List<String> stickerNumbers;
  final Map<String, String?> fieldErrors;
  final bool isValid;
  final bool isSubmitting;
  final List<StickerData> recentStickers;

  StickerFormReady({
    this.awbNumber = '',
    this.fromLocation = '',
    this.toLocation,
    this.weight = 0.0,
    this.itemCount = 1,
    this.stickerNumbers = const [],
    this.fieldErrors = const {},
    this.isValid = false,
    this.isSubmitting = false,
    this.recentStickers = const [],
  });

  StickerFormReady copyWith({
    String? awbNumber,
    String? fromLocation,
    LocationData? toLocation,
    double? weight,
    int? itemCount,
    List<String>? stickerNumbers,
    Map<String, String?>? fieldErrors,
    bool? isValid,
    bool? isSubmitting,
    List<StickerData>? recentStickers,
  }) {
    return StickerFormReady(
      awbNumber: awbNumber ?? this.awbNumber,
      fromLocation: fromLocation ?? this.fromLocation,
      toLocation: toLocation ?? this.toLocation,
      weight: weight ?? this.weight,
      itemCount: itemCount ?? this.itemCount,
      stickerNumbers: stickerNumbers ?? this.stickerNumbers,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      isValid: isValid ?? this.isValid,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      recentStickers: recentStickers ?? this.recentStickers,
    );
  }

  @override
  List<Object?> get props => [
        awbNumber,
        fromLocation,
        toLocation,
        weight,
        itemCount,
        stickerNumbers,
        fieldErrors,
        isValid,
        isSubmitting,
        recentStickers,
      ];
}

class StickerFormSubmitted extends StickerState {
  final List<StickerData> generatedStickers;
  
  StickerFormSubmitted(this.generatedStickers);
  
  @override
  List<Object?> get props => [generatedStickers];
}

class StickerError extends StickerState {
  final String message;
  final String? errorCode;
  
  StickerError(this.message, {this.errorCode});
  
  @override
  List<Object?> get props => [message, errorCode];
}

class StickerSuccess extends StickerState {
  final String message;
  
  StickerSuccess(this.message);
  
  @override
  List<Object?> get props => [message];
}