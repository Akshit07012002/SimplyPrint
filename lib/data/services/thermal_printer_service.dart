import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../models/sticker_data.dart';

class ThermalPrinterService {
  static final ThermalPrinterService _instance = ThermalPrinterService._internal();
  factory ThermalPrinterService() => _instance;
  ThermalPrinterService._internal();

  bool _isConnected = false;
  String? _connectedDeviceName;
  String? _connectedMacAddress;

  bool get isConnected => _isConnected;
  String? get connectedDeviceName => _connectedDeviceName;

  /// Connect to a Bluetooth thermal printer
  Future<bool> connectToPrinter(BluetoothInfo device) async {
    try {
      debugPrint('Attempting to connect to: ${device.name} (${device.macAdress})');
      
      // Connect using MAC address
      final result = await PrintBluetoothThermal.connect(macPrinterAddress: device.macAdress);
      
      if (result == true) {
        _isConnected = true;
        _connectedDeviceName = device.name;
        _connectedMacAddress = device.macAdress;
        debugPrint('Successfully connected to printer: ${device.name}');
        return true;
      } else {
        debugPrint('Failed to connect to printer: ${device.name}');
        return false;
      }
    } catch (e) {
      debugPrint('Error connecting to printer: $e');
      return false;
    }
  }

  /// Disconnect from current printer
  Future<bool> disconnect() async {
    try {
      final result = await PrintBluetoothThermal.disconnect;
      _isConnected = false;
      _connectedDeviceName = null;
      _connectedMacAddress = null;
      debugPrint('Disconnected from printer');
      return result == true;
    } catch (e) {
      debugPrint('Error disconnecting from printer: $e');
      return false;
    }
  }

  /// Print a shipping sticker with ESC/POS commands
  Future<bool> printSticker(StickerData sticker) async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Printing sticker: ${sticker.stickerNumber}');
      
      // Generate ESC/POS commands for the sticker
      final commands = _generateStickerCommands(sticker);
      
      // Send commands to printer
      final result = await PrintBluetoothThermal.writeBytes(commands);
      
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
  Future<bool> printStickers(List<StickerData> stickers) async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Printing ${stickers.length} stickers...');
      
      for (int i = 0; i < stickers.length; i++) {
        final sticker = stickers[i];
        debugPrint('Printing sticker ${i + 1}/${stickers.length}: ${sticker.stickerNumber}');
        
        final success = await printSticker(sticker);
        if (!success) {
          throw Exception('Failed to print sticker ${i + 1}: ${sticker.stickerNumber}');
        }
        
        // Add delay between stickers to prevent printer overload
        if (i < stickers.length - 1) {
          await Future.delayed(Duration(milliseconds: 500));
        }
      }
      
      debugPrint('All ${stickers.length} stickers printed successfully');
      return true;
    } catch (e) {
      debugPrint('Error printing stickers: $e');
      return false;
    }
  }

  /// Generate ESC/POS commands for a shipping sticker
  Uint8List _generateStickerCommands(StickerData sticker) {
    final generator = Generator(PaperSize.mm80, await CapabilityProfile.load());
    final List<int> bytes = [];

    // Initialize printer
    bytes.addAll(generator.reset());
    
    // Set alignment to center
    bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
    
    // Company header
    bytes.addAll(generator.text(
      'SIMPLY PRINT LOGISTICS',
      styles: PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    ));
    
    bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
    
    // Shipping label header
    bytes.addAll(generator.text(
      'SHIPPING LABEL',
      styles: PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size1,
        width: PosTextSize.size1,
      ),
    ));
    
    bytes.addAll(generator.hr());
    
    // AWB Number
    bytes.addAll(generator.text(
      'AWB: ${sticker.awbNumber}',
      styles: PosStyles(align: PosAlign.left, bold: true),
    ));
    
    // Sticker Number
    bytes.addAll(generator.text(
      'Sticker: ${sticker.stickerNumber}',
      styles: PosStyles(align: PosAlign.left, bold: true),
    ));
    
    bytes.addAll(generator.hr());
    
    // From/To locations
    bytes.addAll(generator.text(
      'FROM: ${sticker.fromLocation}',
      styles: PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.text(
      'TO: ${sticker.toLocation}',
      styles: PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.hr());
    
    // Weight and item info
    bytes.addAll(generator.text(
      'Weight: ${sticker.weight} kg',
      styles: PosStyles(align: PosAlign.left),
    ));
    
    bytes.addAll(generator.text(
      'Items: ${sticker.itemCountText}',
      styles: PosStyles(align: PosAlign.left),
    ));
    
    // Generate barcode for AWB number
    bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.barcode(
      Barcode.code128(sticker.awbNumber),
      height: 50,
      align: PosAlign.center,
    ));
    
    bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
    
    // Date and time
    final now = DateTime.now();
    bytes.addAll(generator.text(
      'Printed: ${now.day}/${now.month}/${now.year} ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
      styles: PosStyles(align: PosAlign.center, height: PosTextSize.size1),
    ));
    
    bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
    
    // Cut paper
    bytes.addAll(generator.cut());
    
    return Uint8List.fromList(bytes);
  }

  /// Test print connection
  Future<bool> testPrint() async {
    if (!_isConnected) {
      throw Exception('Not connected to printer');
    }

    try {
      debugPrint('Sending test print...');
      
      // Generate simple test print commands
      final generator = Generator(PaperSize.mm80, await CapabilityProfile.load());
      final List<int> bytes = [];
      
      bytes.addAll(generator.reset());
      bytes.addAll(generator.text(
        'TEST PRINT',
        styles: PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ));
      bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
      bytes.addAll(generator.text(
        'Connection successful!',
        styles: PosStyles(align: PosAlign.center),
      ));
      bytes.addAll(generator.text('', styles: PosStyles(align: PosAlign.center)));
      bytes.addAll(generator.cut());
      
      final result = await PrintBluetoothThermal.writeBytes(Uint8List.fromList(bytes));
      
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

  /// Get printer status
  Future<String> getPrinterStatus() async {
    if (!_isConnected) {
      return 'Not connected';
    }
    
    try {
      // This would require additional implementation based on printer model
      return 'Connected to $_connectedDeviceName';
    } catch (e) {
      return 'Status unknown: $e';
    }
  }
}
