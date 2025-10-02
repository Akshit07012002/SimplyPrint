import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/location_data.dart';

class PincodeService {
  static List<LocationData> _pincodeData = [];
  static bool _isLoaded = false;

  static Future<void> _loadPincodeData() async {
    if (_isLoaded) return;
    
    try {
      final String csvString = await rootBundle.loadString('assets/data/pincodes.csv');
      final List<String> lines = csvString.split('\n');
      
      _pincodeData = lines
          .skip(1) // Skip header row
          .where((line) => line.trim().isNotEmpty)
          .map((line) {
            final List<String> columns = line.split(',');
            if (columns.length >= 2) {
              return LocationData.fromCsv(columns);
            }
            return null;
          })
          .where((location) => location != null)
          .cast<LocationData>()
          .toList();
      
      _isLoaded = true;
    } catch (e) {
      print('Error loading pincode data: $e');
      _pincodeData = [];
    }
  }

  static Future<LocationData?> getLocationByPincode(String pincode) async {
    await _loadPincodeData();
    
    if (pincode.trim().isEmpty) return null;
    
    try {
      return _pincodeData.firstWhere(
        (location) => location.pincode == pincode.trim(),
        orElse: () => throw StateError('Pincode not found'),
      );
    } catch (e) {
      return null;
    }
  }

  static Future<List<LocationData>> searchPincodes(String query) async {
    await _loadPincodeData();
    
    if (query.trim().isEmpty) return [];
    
    final searchQuery = query.trim().toLowerCase();
    return _pincodeData.where((location) {
      return location.pincode.contains(searchQuery) ||
             location.area.toLowerCase().contains(searchQuery);
    }).take(10).toList(); // Limit to 10 results
  }

  static Future<bool> isPincodeValid(String pincode) async {
    final location = await getLocationByPincode(pincode);
    return location != null;
  }
}
