import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import '../../data/services/bluetooth_printer_service.dart';

class BluetoothPrinterDialog extends StatefulWidget {
  final Function(BluetoothInfo)? onPrinterSelected;

  const BluetoothPrinterDialog({
    super.key,
    this.onPrinterSelected,
  });

  @override
  State<BluetoothPrinterDialog> createState() => _BluetoothPrinterDialogState();
}

class _BluetoothPrinterDialogState extends State<BluetoothPrinterDialog> {
  final BluetoothPrinterService _printerService = BluetoothPrinterService();
  List<BluetoothInfo> _devices = [];
  bool _isLoading = true;
  Set<String> _connectingDevices = {}; // Track which specific devices are connecting
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadPairedDevices();
  }

  Future<void> _loadPairedDevices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final isBluetoothOn = await _printerService.isBluetoothAvailable();
      if (!isBluetoothOn) {
        setState(() {
          _errorMessage = 'Bluetooth is not enabled. Please enable Bluetooth and try again.';
          _isLoading = false;
        });
        return;
      }

      final devices = await _printerService.getPairedDevices();
      setState(() {
        _devices = devices;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading Bluetooth devices: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _connectToPrinter(BluetoothInfo device) async {
    setState(() {
      _connectingDevices.add(device.macAdress);
    });

    try {
      final success = await _printerService.connectToPrinter(device);
      if (success) {
        // Test print to verify connection
        final testSuccess = await _printerService.testPrint();
        if (testSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Connected to ${device.name} successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onPrinterSelected?.call(device);
          Navigator.pop(context);
        } else {
          throw Exception('Test print failed');
        }
      } else {
        throw Exception('Failed to connect to printer');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to connect: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _connectingDevices.remove(device.macAdress);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.bluetooth, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select Bluetooth Printer',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            
            // Content
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Refresh button
                    ElevatedButton.icon(
                      onPressed: _loadPairedDevices,
                      icon: Icon(Icons.refresh),
                      label: Text('Refresh'),
                    ),
                    
                    SizedBox(height: 16),
                    
                    // Device list or loading/error
                    Expanded(
                      child: _buildContent(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading Bluetooth devices...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
            SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPairedDevices,
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_devices.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.print_disabled, size: 48, color: Colors.grey.shade400),
              SizedBox(height: 16),
              Text(
                'No Printers Found',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'No thermal printers detected.\nPair a printer in Bluetooth settings first.',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  // Simulate connecting to a mock printer
                  final mockDevice = BluetoothInfo(
                    name: 'Mock Printer',
                    macAdress: '00:00:00:00:00:00',
                  );
                  _connectToPrinter(mockDevice);
                },
                icon: Icon(Icons.print),
                label: Text('Use Mock Printer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: _devices.length,
      itemBuilder: (context, index) {
        final device = _devices[index];
        final isConnecting = _connectingDevices.contains(device.macAdress);
        
        return Card(
          margin: EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isConnecting ? Colors.orange.shade100 : Colors.blue.shade100,
              child: Icon(
                isConnecting ? Icons.bluetooth_searching : Icons.print, 
                color: isConnecting ? Colors.orange.shade700 : Colors.blue.shade700,
              ),
            ),
            title: Text(
              device.name,
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MAC: ${device.macAdress}'),
                if (isConnecting)
                  Text(
                    'Connecting...',
                    style: TextStyle(
                      color: Colors.orange.shade700,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
            trailing: isConnecting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : ElevatedButton(
                    onPressed: () => _connectToPrinter(device),
                    child: Text('Connect'),
                  ),
            onTap: isConnecting ? null : () => _connectToPrinter(device),
          ),
        );
      },
    );
  }
}
