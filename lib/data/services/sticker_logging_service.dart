import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../models/sticker_log_model.dart';
import '../models/sticker_data.dart';
import '../models/user_model.dart';
import '../../core/constants/firebase_constants.dart';

class StickerLoggingService {
  static final StickerLoggingService _instance = StickerLoggingService._internal();
  factory StickerLoggingService() => _instance;
  StickerLoggingService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<StickerLogModel> _offlineQueue = [];

  // Log sticker generation
  Future<void> logStickerGeneration({
    required UserModel user,
    required List<StickerData> stickers,
  }) async {
    try {
      final batch = _firestore.batch();
      
      for (final sticker in stickers) {
        final stickerLog = StickerLogModel.fromStickerData(
          userId: user.uid,
          userName: user.name,
          warehouseId: user.warehouseId,
          stickerData: sticker,
          status: FirebaseConstants.stickerStatusGenerated,
        );

        final docRef = _firestore
            .collection(FirebaseConstants.stickersCollection)
            .doc();
        
        batch.set(docRef, stickerLog.toJson());
      }

      await batch.commit();
      debugPrint('Logged ${stickers.length} sticker generations');
    } catch (e) {
      debugPrint('Failed to log sticker generation: $e');
      // Add to offline queue
      for (final sticker in stickers) {
        _addToOfflineQueue(
          StickerLogModel.fromStickerData(
            userId: user.uid,
            userName: user.name,
            warehouseId: user.warehouseId,
            stickerData: sticker,
            status: FirebaseConstants.stickerStatusGenerated,
          ),
        );
      }
    }
  }

  // Log sticker printing
  Future<void> logStickerPrinting({
    required UserModel user,
    required List<StickerData> stickers,
    required String printerName,
  }) async {
    try {
      final batch = _firestore.batch();
      
      for (final sticker in stickers) {
        // Find existing log entry or create new one
        final query = await _firestore
            .collection(FirebaseConstants.stickersCollection)
            .where('stickerData.stickerNumber', isEqualTo: sticker.stickerNumber)
            .where('userId', isEqualTo: user.uid)
            .limit(1)
            .get();

        if (query.docs.isNotEmpty) {
          // Update existing entry
          final docRef = query.docs.first.reference;
          batch.update(docRef, {
            'status': FirebaseConstants.stickerStatusPrinted,
            'printedAt': Timestamp.fromDate(DateTime.now()),
            'printerName': printerName,
          });
        } else {
          // Create new entry (shouldn't happen normally)
          final stickerLog = StickerLogModel.fromStickerData(
            userId: user.uid,
            userName: user.name,
            warehouseId: user.warehouseId,
            stickerData: sticker,
            status: FirebaseConstants.stickerStatusPrinted,
            printerName: printerName,
          );

          final docRef = _firestore
              .collection(FirebaseConstants.stickersCollection)
              .doc();
          
          batch.set(docRef, stickerLog.toJson());
        }
      }

      await batch.commit();
      debugPrint('Logged ${stickers.length} sticker prints');
    } catch (e) {
      debugPrint('Failed to log sticker printing: $e');
      // Add to offline queue
      for (final sticker in stickers) {
        _addToOfflineQueue(
          StickerLogModel.fromStickerData(
            userId: user.uid,
            userName: user.name,
            warehouseId: user.warehouseId,
            stickerData: sticker,
            status: FirebaseConstants.stickerStatusPrinted,
            printerName: printerName,
          ),
        );
      }
    }
  }

  // Get sticker logs for a user
  Future<List<StickerLogModel>> getUserStickerLogs({
    required String userId,
    int limit = 50,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _firestore
          .collection(FirebaseConstants.stickersCollection)
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true);

      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final querySnapshot = await query.limit(limit).get();
      
      return querySnapshot.docs
          .map((doc) => StickerLogModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get sticker logs: $e');
    }
  }

  // Get all sticker logs (Admin only)
  Future<List<StickerLogModel>> getAllStickerLogs({
    int limit = 100,
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    try {
      Query query = _firestore
          .collection(FirebaseConstants.stickersCollection)
          .orderBy('createdAt', descending: true);

      if (warehouseId != null) {
        query = query.where('warehouseId', isEqualTo: warehouseId);
      }

      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final querySnapshot = await query.limit(limit).get();
      
      return querySnapshot.docs
          .map((doc) => StickerLogModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get all sticker logs: $e');
    }
  }

  // Get sticker analytics (Admin only)
  Future<Map<String, dynamic>> getStickerAnalytics({
    DateTime? startDate,
    DateTime? endDate,
    String? warehouseId,
  }) async {
    try {
      Query query = _firestore.collection(FirebaseConstants.stickersCollection);

      if (warehouseId != null) {
        query = query.where('warehouseId', isEqualTo: warehouseId);
      }

      if (startDate != null) {
        query = query.where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final querySnapshot = await query.get();
      final logs = querySnapshot.docs
          .map((doc) => StickerLogModel.fromFirestore(doc))
          .toList();

      // Calculate analytics
      final totalStickers = logs.length;
      final printedStickers = logs.where((log) => log.isPrinted).length;
      final generatedStickers = logs.where((log) => log.isGenerated).length;
      final cancelledStickers = logs.where((log) => log.isCancelled).length;

      // User statistics
      final userStats = <String, int>{};
      for (final log in logs) {
        userStats[log.userName] = (userStats[log.userName] ?? 0) + 1;
      }

      // Daily statistics
      final dailyStats = <String, int>{};
      for (final log in logs) {
        final dateKey = '${log.createdAt.year}-${log.createdAt.month.toString().padLeft(2, '0')}-${log.createdAt.day.toString().padLeft(2, '0')}';
        dailyStats[dateKey] = (dailyStats[dateKey] ?? 0) + 1;
      }

      return {
        'totalStickers': totalStickers,
        'printedStickers': printedStickers,
        'generatedStickers': generatedStickers,
        'cancelledStickers': cancelledStickers,
        'printRate': totalStickers > 0 ? (printedStickers / totalStickers * 100).round() : 0,
        'userStats': userStats,
        'dailyStats': dailyStats,
      };
    } catch (e) {
      throw Exception('Failed to get sticker analytics: $e');
    }
  }

  // Real-time sticker logs stream
  Stream<List<StickerLogModel>> getStickerLogsStream({
    String? userId,
    String? warehouseId,
    int limit = 50,
  }) {
    Query query = _firestore
        .collection(FirebaseConstants.stickersCollection)
        .orderBy('createdAt', descending: true);

    if (userId != null) {
      query = query.where('userId', isEqualTo: userId);
    }

    if (warehouseId != null) {
      query = query.where('warehouseId', isEqualTo: warehouseId);
    }

    return query.limit(limit).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => StickerLogModel.fromFirestore(doc))
          .toList(),
    );
  }

  // Add to offline queue
  void _addToOfflineQueue(StickerLogModel log) {
    _offlineQueue.add(log);
    debugPrint('Added to offline queue. Queue size: ${_offlineQueue.length}');
  }

  // Sync offline queue when connection is restored
  Future<void> syncOfflineQueue() async {
    if (_offlineQueue.isEmpty) return;

    try {
      final connectivityResults = await Connectivity().checkConnectivity();
      if (connectivityResults.contains(ConnectivityResult.none)) {
        return; // Still offline
      }

      final batch = _firestore.batch();
      final logsToSync = List<StickerLogModel>.from(_offlineQueue);

      for (final log in logsToSync) {
        final docRef = _firestore
            .collection(FirebaseConstants.stickersCollection)
            .doc();
        
        batch.set(docRef, log.toJson());
      }

      await batch.commit();
      _offlineQueue.clear();
      debugPrint('Synced ${logsToSync.length} offline logs');
    } catch (e) {
      debugPrint('Failed to sync offline queue: $e');
    }
  }

  // Get offline queue size
  int get offlineQueueSize => _offlineQueue.length;
}
