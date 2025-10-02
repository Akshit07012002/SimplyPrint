import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sticker_data.dart';

class StickerRepository {
  static const String _lastStickerNumberKey = 'last_sticker_number';
  static const String _recentStickersKey = 'recent_stickers';

  Future<String> generateUniqueNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final lastNumber = prefs.getInt(_lastStickerNumberKey) ?? 1000000000;
    final nextNumber = lastNumber + 1;
    
    await prefs.setInt(_lastStickerNumberKey, nextNumber);
    return nextNumber.toString();
  }

  Future<List<String>> generateStickerNumbers(int count) async {
    final prefs = await SharedPreferences.getInstance();
    final lastBatchNumber = prefs.getInt('last_batch_number') ?? 0;
    final lastUnitNumber = prefs.getInt('last_unit_number') ?? 0;
    
    final now = DateTime.now();
    final datePrefix = '${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    
    final stickerNumbers = <String>[];
    
    // Generate batch number (increment if we have more than 99 units in current batch)
    int currentBatch = lastBatchNumber;
    int currentUnit = lastUnitNumber;
    
    for (int i = 0; i < count; i++) {
      currentUnit++;
      
      // If unit exceeds 99, move to next batch
      if (currentUnit > 99) {
        currentBatch++;
        currentUnit = 1;
      }
      
      final batchStr = currentBatch.toString().padLeft(2, '0'); // Changed to 2 digits
      final unitStr = currentUnit.toString().padLeft(2, '0');
      final stickerNumber = '$datePrefix/$batchStr/$unitStr';
      stickerNumbers.add(stickerNumber);
    }
    
    // DON'T update the last batch and unit numbers yet - only reserve when printed
    // await prefs.setInt('last_batch_number', currentBatch);
    // await prefs.setInt('last_unit_number', currentUnit);
    
    return stickerNumbers;
  }

  Future<void> reserveStickerNumbers(List<String> stickerNumbers) async {
    final prefs = await SharedPreferences.getInstance();
    final lastBatchNumber = prefs.getInt('last_batch_number') ?? 0;
    final lastUnitNumber = prefs.getInt('last_unit_number') ?? 0;
    
    // Parse the last sticker number to get current batch and unit
    if (stickerNumbers.isNotEmpty) {
      final lastSticker = stickerNumbers.last;
      final parts = lastSticker.split('/');
      if (parts.length == 3) {
        final batchStr = parts[1];
        final unitStr = parts[2];
        final batch = int.tryParse(batchStr) ?? lastBatchNumber;
        final unit = int.tryParse(unitStr) ?? lastUnitNumber;
        
        // Now reserve these numbers by updating the stored values
        await prefs.setInt('last_batch_number', batch);
        await prefs.setInt('last_unit_number', unit);
      }
    }
  }

  Future<void> saveStickerData(StickerData stickerData) async {
    final prefs = await SharedPreferences.getInstance();
    final recentStickers = await getRecentStickers();
    
    // Add new sticker to the beginning
    recentStickers.insert(0, stickerData);
    
    // Keep only last 20 stickers
    if (recentStickers.length > 20) {
      recentStickers.removeRange(20, recentStickers.length);
    }
    
    final jsonList = recentStickers.map((s) => s.toJson()).toList();
    await prefs.setString(_recentStickersKey, jsonEncode(jsonList));
  }

  Future<List<StickerData>> getRecentStickers({int limit = 10}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_recentStickersKey);
    
    if (jsonString == null) return [];
    
    try {
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((json) => StickerData.fromJson(json as Map<String, dynamic>))
          .take(limit)
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> clearRecentStickers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentStickersKey);
  }
}
