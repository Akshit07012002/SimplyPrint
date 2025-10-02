import 'package:equatable/equatable.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'sticker_data.dart';

class StickerLogModel extends Equatable {
  final String id;
  final String userId;
  final String userName;
  final String? warehouseId;
  final StickerData stickerData;
  final String status; // 'generated', 'printed', 'cancelled'
  final DateTime createdAt;
  final DateTime? printedAt;
  final String? printerName;
  final Map<String, dynamic>? metadata;

  const StickerLogModel({
    required this.id,
    required this.userId,
    required this.userName,
    this.warehouseId,
    required this.stickerData,
    required this.status,
    required this.createdAt,
    this.printedAt,
    this.printerName,
    this.metadata,
  });

  bool get isPrinted => status == 'printed';
  bool get isGenerated => status == 'generated';
  bool get isCancelled => status == 'cancelled';

  StickerLogModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? warehouseId,
    StickerData? stickerData,
    String? status,
    DateTime? createdAt,
    DateTime? printedAt,
    String? printerName,
    Map<String, dynamic>? metadata,
  }) {
    return StickerLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      warehouseId: warehouseId ?? this.warehouseId,
      stickerData: stickerData ?? this.stickerData,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      printedAt: printedAt ?? this.printedAt,
      printerName: printerName ?? this.printerName,
      metadata: metadata ?? this.metadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'warehouseId': warehouseId,
      'stickerData': stickerData.toJson(),
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'printedAt': printedAt != null ? Timestamp.fromDate(printedAt!) : null,
      'printerName': printerName,
      'metadata': metadata,
    };
  }

  factory StickerLogModel.fromJson(Map<String, dynamic> json) {
    return StickerLogModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      warehouseId: json['warehouseId'],
      stickerData: StickerData.fromJson(json['stickerData'] ?? {}),
      status: json['status'] ?? 'generated',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      printedAt: (json['printedAt'] as Timestamp?)?.toDate(),
      printerName: json['printerName'],
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  factory StickerLogModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StickerLogModel.fromJson({...data, 'id': doc.id});
  }

  factory StickerLogModel.fromStickerData({
    required String userId,
    required String userName,
    String? warehouseId,
    required StickerData stickerData,
    String status = 'generated',
    String? printerName,
  }) {
    return StickerLogModel(
      id: '', // Will be set by Firestore
      userId: userId,
      userName: userName,
      warehouseId: warehouseId,
      stickerData: stickerData,
      status: status,
      createdAt: DateTime.now(),
      printedAt: status == 'printed' ? DateTime.now() : null,
      printerName: printerName,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        userName,
        warehouseId,
        stickerData,
        status,
        createdAt,
        printedAt,
        printerName,
        metadata,
      ];
}
