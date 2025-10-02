import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../models/sticker_data.dart';
import '../../presentation/widgets/mock_print_dialog.dart';

class BluetoothPrinterService {
  static final BluetoothPrinterService _instance = BluetoothPrinterService._internal();
  factory BluetoothPrinterService() => _instance;
  BluetoothPrinterService._internal();

  bool _isConnected = false;
  String? _connectedDeviceName;

  bool get isConnected => _isConnected;
  String? get connectedDeviceName => _connectedDeviceName;

  /// Check if Bluetooth is available and enabled
  Future<bool> isBluetoothAvailable() async {
    try {
      // Check if Bluetooth is enabled using the correct API
      final isEnabled = await PrintBluetoothThermal.bluetoothEnabled;
      debugPrint('Bluetooth status: $isEnabled');
      return isEnabled;
    } catch (e) {
      debugPrint('Error checking Bluetooth availability: $e');
      return false;
    }
  }

  /// Get list of paired Bluetooth devices (filtered for printers)
  Future<List<BluetoothInfo>> getPairedDevices() async {
    try {
      // Get actual paired Bluetooth devices using the correct API
      final devices = await PrintBluetoothThermal.pairedBluetooths;
      debugPrint('Found ${devices.length} paired devices');
      
      // Filter for printer-like devices with better detection
      final printerDevices = devices.where((device) {
        final name = device.name.toLowerCase();
        final macAddress = device.macAdress.toLowerCase();
        
        // Check for common printer keywords
        final isPrinterByName = name.contains('printer') || 
                               name.contains('thermal') || 
                               name.contains('pos') ||
                               name.contains('receipt') ||
                               name.contains('label') ||
                               name.contains('print') ||
                               name.contains('epson') ||
                               name.contains('star') ||
                               name.contains('citizen') ||
                               name.contains('zebra') ||
                               name.contains('bixolon') ||
                               name.contains('tsp') ||
                               name.contains('tm-');
        
        // Check for common printer MAC address patterns (some printers have recognizable patterns)
        final isPrinterByMac = macAddress.startsWith('00:11:') || // Some Epson printers
                              macAddress.startsWith('00:15:') || // Some Star printers
                              macAddress.startsWith('00:16:') || // Some Citizen printers
                              macAddress.startsWith('00:17:');   // Some other printer brands
        
        return isPrinterByName || isPrinterByMac;
      }).toList();
      
      debugPrint('Filtered to ${printerDevices.length} printer-like devices');
      
      // If no printer-specific devices found, show a message
      if (printerDevices.isEmpty) {
        debugPrint('No printer-like devices found. Consider pairing a thermal printer first.');
      }
      
      return printerDevices;
    } catch (e) {
      debugPrint('Error getting paired devices: $e');
      return [];
    }
  }

  /// Connect to a Bluetooth printer with enhanced error handling
  Future<bool> connectToPrinter(BluetoothInfo device) async {
    try {
      debugPrint('Attempting to connect to: ${device.name} (${device.macAdress})');
      
      // Attempt real connection using the correct API
      final result = await PrintBluetoothThermal.connect(macPrinterAddress: device.macAdress);
      
      if (result == true) {
        _isConnected = true;
        _connectedDeviceName = device.name;
        debugPrint('Successfully connected to printer: ${device.name}');
        
        // Test connection with a simple command
        await _testConnection();
        
        return true;
      } else {
        debugPrint('Failed to connect to printer: ${device.name}');
        throw PrinterException('Failed to establish connection to ${device.name}');
      }
    } catch (e) {
      debugPrint('Error connecting to printer: $e');
      if (e is PrinterException) rethrow;
      throw PrinterException('Connection failed: $e');
    }
  }

  /// Test printer connection with ESC @ command
  Future<void> _testConnection() async {
    try {
      final List<int> testCommand = [27, 64]; // ESC @ (Initialize printer)
      await PrintBluetoothThermal.writeBytes(testCommand);
      debugPrint('Connection test successful');
    } catch (e) {
      debugPrint('Connection test failed: $e');
      throw PrinterException('Connection test failed: $e');
    }
  }

  /// Disconnect from current printer
  Future<bool> disconnect() async {
    try {
      final result = await PrintBluetoothThermal.disconnect;
      _isConnected = false;
      _connectedDeviceName = null;
      debugPrint('Disconnected from printer');
      return result == true;
    } catch (e) {
      debugPrint('Error disconnecting from printer: $e');
      return false;
    }
  }

  /// Print a single sticker with ESC/POS commands
  Future<bool> printSticker(StickerData sticker) async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Printing sticker: ${sticker.stickerNumber}');
      
      // Generate ESC/POS commands for the sticker
      final bytes = await _generateStickerCommands(sticker);
      
      // Send commands to printer
      final result = await PrintBluetoothThermal.writeBytes(bytes);
      
      if (result == true) {
        debugPrint('Sticker printed successfully: ${sticker.stickerNumber}');
        return true;
      } else {
        debugPrint('Failed to print sticker: ${sticker.stickerNumber}');
        return false;
      }
    } catch (e) {
      debugPrint('Error printing sticker: $e');
      return false;
    }
  }

  /// Print multiple stickers sequentially
  Future<bool> printStickers(List<StickerData> stickers, BuildContext context) async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Printing ${stickers.length} stickers...');
      
      // Show progress dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Printing ${stickers.length} stickers...'),
            ],
          ),
        ),
      );
      
      // Print each sticker sequentially
      for (int i = 0; i < stickers.length; i++) {
        final sticker = stickers[i];
        debugPrint('Printing sticker ${i + 1}/${stickers.length}: ${sticker.stickerNumber}');
        
        final success = await printSticker(sticker);
        if (!success) {
          Navigator.of(context).pop(); // Close progress dialog
          throw Exception('Failed to print sticker ${i + 1}: ${sticker.stickerNumber}');
        }
        
        // Add delay between stickers to prevent printer overload
        if (i < stickers.length - 1) {
          await Future.delayed(Duration(milliseconds: 500));
        }
      }
      
      Navigator.of(context).pop(); // Close progress dialog
      debugPrint('Successfully printed ${stickers.length} stickers');
      return true;
    } catch (e) {
      Navigator.of(context).pop(); // Close progress dialog on error
      debugPrint('Error printing stickers: $e');
      return false;
    }
  }

  /// Test print connection with actual ESC/POS commands
  Future<bool> testPrint() async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Sending test print...');
      
      // Generate test print commands
      final bytes = await _generateTestPrintCommands();
      
      // Send test commands to printer
      final result = await PrintBluetoothThermal.writeBytes(bytes);
      
      if (result == true) {
        debugPrint('Test print successful');
        return true;
      } else {
        debugPrint('Test print failed');
        return false;
      }
    } catch (e) {
      debugPrint('Error in test print: $e');
      return false;
    }
  }

  /// Generate ESC/POS commands for a shipping sticker
  Future<Uint8List> _generateStickerCommands(StickerData sticker) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final List<int> bytes = [];

    // Initialize printer
    bytes.addAll(generator.reset());
    
    // Company header
    bytes.addAll(generator.text(
      'SIMPLY PRINT LOGISTICS',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    ));
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    
    // Shipping label header
    bytes.addAll(generator.text(
      'SHIPPING LABEL',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size1,
        width: PosTextSize.size1,
      ),
    ));
    
    bytes.addAll(generator.hr());
    
    // AWB Number (scanned via your barcode system)
    bytes.addAll(generator.text(
      'AWB: ${sticker.awbNumber}',
      styles: const PosStyles(align: PosAlign.left, bold: true),
    ));
    
    // Sticker Number (your smart numbering system)
    bytes.addAll(generator.text(
      'Sticker: ${sticker.stickerNumber}',
      styles: const PosStyles(align: PosAlign.left, bold: true),
    ));
    
    bytes.addAll(generator.hr());
    
    // From/To locations (using your pincode database)
    bytes.addAll(generator.text(
      'FROM: ${sticker.fromLocation}',
      styles: const PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.text(
      'TO: ${sticker.toLocation}',
      styles: const PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.hr());
    
    // Weight and item info
    bytes.addAll(generator.text(
      'Weight: ${sticker.weight} kg',
      styles: const PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.text(
      'Items: ${sticker.itemCountText}',
      styles: const PosStyles(align: PosAlign.left),
    ));
    
    // Generate barcode for AWB number
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    try {
      bytes.addAll(generator.barcode(
        Barcode.code128([sticker.awbNumber]),
        height: 50,
        align: PosAlign.center,
      ));
    } catch (e) {
      // Barcode not supported, continue without it
      debugPrint('Barcode generation failed: $e');
    }
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    
    // Date and time
    final now = DateTime.now();
    bytes.addAll(generator.text(
      'Printed: ${_formatDateTime(now)}',
      styles: const PosStyles(align: PosAlign.center, height: PosTextSize.size1),
    ));
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    
    // Cut paper
    bytes.addAll(generator.cut());
    
    return Uint8List.fromList(bytes);
  }

  /// Generate test print commands
  Future<Uint8List> _generateTestPrintCommands() async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    final List<int> bytes = [];

    bytes.addAll(generator.reset());
    
    bytes.addAll(generator.text(
      'PRINTER TEST',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
      ),
    ));
    
    bytes.addAll(generator.hr());
    bytes.addAll(generator.text('Connected to: $_connectedDeviceName'));
    bytes.addAll(generator.text('Time: ${_formatDateTime(DateTime.now())}'));
    bytes.addAll(generator.hr());
    
    bytes.addAll(generator.text('Font Test:'));
    bytes.addAll(generator.text('Normal text'));
    bytes.addAll(generator.text(
      'Bold text',
      styles: const PosStyles(bold: true),
    ));
    bytes.addAll(generator.text(
      'Large text',
      styles: const PosStyles(height: PosTextSize.size2),
    ));
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.text('Alignment:'));
    bytes.addAll(generator.text('Left', styles: const PosStyles(align: PosAlign.left)));
    bytes.addAll(generator.text('Center', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.text('Right', styles: const PosStyles(align: PosAlign.right)));
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.text(
      'Test Complete ✓',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
      ),
    ));
    
    bytes.addAll(generator.text('', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.cut());
    
    return Uint8List.fromList(bytes);
  }

  /// Format DateTime for display
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/'
           '${dateTime.month.toString().padLeft(2, '0')}/'
           '${dateTime.year} '
           '${dateTime.hour.toString().padLeft(2, '0')}:'
           '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  /// Check if a specific device is available (paired and reachable)
  Future<bool> isDeviceAvailable(BluetoothInfo device) async {
    try {
      // Try a quick connection test to see if device is reachable
      final result = await PrintBluetoothThermal.connect(macPrinterAddress: device.macAdress);
      if (result == true) {
        // Immediately disconnect since we were just testing
        await PrintBluetoothThermal.disconnect;
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Device ${device.name} not available: $e');
      return false;
    }
  }

  /// Get list of available printers (paired and reachable)
  Future<List<BluetoothInfo>> getAvailablePrinters() async {
    try {
      final pairedDevices = await getPairedDevices();
      final availableDevices = <BluetoothInfo>[];
      
      for (final device in pairedDevices) {
        if (await isDeviceAvailable(device)) {
          availableDevices.add(device);
        }
      }
      
      debugPrint('Found ${availableDevices.length} available printers out of ${pairedDevices.length} paired');
      return availableDevices;
    } catch (e) {
      debugPrint('Error checking available printers: $e');
      return [];
    }
  }

  /// Check if printer is still connected
  Future<bool> isPrinterStillConnected() async {
    try {
      return await PrintBluetoothThermal.connectionStatus;
    } catch (e) {
      debugPrint('Error checking connection status: $e');
      return false;
    }
  }

  /// Get printer status information
  Future<String> getPrinterStatus() async {
    if (!_isConnected) {
      return 'Not connected';
    }
    
    try {
      final isConnected = await isPrinterStillConnected();
      if (isConnected) {
        return 'Connected to $_connectedDeviceName';
      } else {
        _isConnected = false;
        _connectedDeviceName = null;
        return 'Connection lost';
      }
    } catch (e) {
      return 'Status unknown: $e';
    }
  }

  /// Print a simple text message (for debugging)
  Future<bool> printText(String text) async {
    if (!_isConnected) {
      throw PrinterException('Not connected to printer');
    }

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm80, profile);
      final bytes = generator.text(text);
      
      final result = await PrintBluetoothThermal.writeBytes(bytes);
      return result == true;
    } catch (e) {
      debugPrint('Error printing text: $e');
      return false;
    }
  }
}

/// Custom exception for printer-related errors
class PrinterException implements Exception {
  final String message;
  final String? code;
  
  const PrinterException(this.message, {this.code});
  
  @override
  String toString() => 'PrinterException: $message';
}
