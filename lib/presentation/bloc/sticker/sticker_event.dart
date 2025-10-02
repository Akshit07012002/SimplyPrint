import 'package:equatable/equatable.dart';
import '../../../data/models/location_data.dart';

// EVENTS
abstract class StickerEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class StickerFormInitialized extends StickerEvent {}

class AwbNumberChanged extends StickerEvent {
  final String awbNumber;
  AwbNumberChanged(this.awbNumber);
  @override
  List<Object?> get props => [awbNumber];
}

class AwbNumberScanned extends StickerEvent {
  final String scannedCode;
  AwbNumberScanned(this.scannedCode);
  @override
  List<Object?> get props => [scannedCode];
}

class FromLocationChanged extends StickerEvent {
  final String fromLocation;
  FromLocationChanged(this.fromLocation);
  @override
  List<Object?> get props => [fromLocation];
}

class ToLocationChanged extends StickerEvent {
  final LocationData? toLocation;
  ToLocationChanged(this.toLocation);
  @override
  List<Object?> get props => [toLocation];
}

class WeightChanged extends StickerEvent {
  final double weight;
  WeightChanged(this.weight);
  @override
  List<Object?> get props => [weight];
}

class ItemCountChanged extends StickerEvent {
  final int itemCount;
  ItemCountChanged(this.itemCount);
  @override
  List<Object?> get props => [itemCount];
}

class GenerateStickerNumber extends StickerEvent {}

class ValidateForm extends StickerEvent {}

class SubmitForm extends StickerEvent {}

class ResetForm extends StickerEvent {}

class LoadRecentStickers extends StickerEvent {}