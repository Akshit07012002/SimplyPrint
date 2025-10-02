import 'package:equatable/equatable.dart';

class StickerData extends Equatable {
  final String awbNumber;
  final String fromLocation;
  final String toLocation;
  final double weight;
  final String stickerNumber;
  final int itemCount;
  final int currentItem;
  final DateTime createdAt;

  const StickerData({
    required this.awbNumber,
    required this.fromLocation,
    required this.toLocation,
    required this.weight,
    required this.stickerNumber,
    required this.itemCount,
    this.currentItem = 1,
    required this.createdAt,
  });

  StickerData copyWith({
    String? awbNumber,
    String? fromLocation,
    String? toLocation,
    double? weight,
    String? stickerNumber,
    int? itemCount,
    int? currentItem,
    DateTime? createdAt,
  }) {
    return StickerData(
      awbNumber: awbNumber ?? this.awbNumber,
      fromLocation: fromLocation ?? this.fromLocation,
      toLocation: toLocation ?? this.toLocation,
      weight: weight ?? this.weight,
      stickerNumber: stickerNumber ?? this.stickerNumber,
      itemCount: itemCount ?? this.itemCount,
      currentItem: currentItem ?? this.currentItem,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  bool get isValid {
    return awbNumber.isNotEmpty &&
        fromLocation.isNotEmpty &&
        toLocation.isNotEmpty &&
        weight > 0 &&
        stickerNumber.isNotEmpty &&
        itemCount > 0;
  }

  String get itemCountText => '$currentItem/$itemCount';

  Map<String, dynamic> toJson() {
    return {
      'awbNumber': awbNumber,
      'fromLocation': fromLocation,
      'toLocation': toLocation,
      'weight': weight,
      'stickerNumber': stickerNumber,
      'itemCount': itemCount,
      'currentItem': currentItem,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory StickerData.fromJson(Map<String, dynamic> json) {
    return StickerData(
      awbNumber: json['awbNumber'] ?? '',
      fromLocation: json['fromLocation'] ?? '',
      toLocation: json['toLocation'] ?? '',
      weight: (json['weight'] ?? 0.0).toDouble(),
      stickerNumber: json['stickerNumber'] ?? '',
      itemCount: json['itemCount'] ?? 1,
      currentItem: json['currentItem'] ?? 1,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [
        awbNumber,
        fromLocation,
        toLocation,
        weight,
        stickerNumber,
        itemCount,
        currentItem,
        createdAt,
      ];
}
