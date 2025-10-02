import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sticker/sticker_bloc.dart';
import '../bloc/sticker/sticker_event.dart';
import '../bloc/sticker/sticker_state.dart';
import '../bloc/barcode/barcode_bloc.dart';
import '../bloc/barcode/barcode_state.dart';
import '../bloc/app/app_bloc.dart';
import '../bloc/app/app_event.dart';
import '../bloc/app/app_state.dart';
import '../../data/models/sticker_data.dart';
import '../../data/models/location_data.dart';
import '../widgets/barcode_scanner_widget.dart';
import '../widgets/pincode_search_field.dart';
import '../widgets/sticker_preview_widget.dart';
import '../widgets/bluetooth_printer_dialog.dart';
import '../../data/services/bluetooth_printer_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _awbController = TextEditingController();
  final _fromController = TextEditingController(text: 'BHIWANDI - 421302');
  final _weightController = TextEditingController();
  final _itemCountController = TextEditingController(text: '1');
  final BluetoothPrinterService _printerService = BluetoothPrinterService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Advanced Sticker Printer'),
        actions: [
          // Bluetooth Printer Status
          StreamBuilder<bool>(
            stream: Stream.periodic(Duration(seconds: 1)).map((_) => _printerService.isConnected),
            builder: (context, snapshot) {
              final isConnected = snapshot.data ?? false;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Test Print Button (only show when connected)
                  if (isConnected)
                    IconButton(
                      icon: Icon(Icons.print_outlined),
                      onPressed: _testPrint,
                      tooltip: 'Test Print',
                    ),
                  // Connection Status Button
                  IconButton(
                    icon: Icon(
                      isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                      color: isConnected ? Colors.green : Colors.grey,
                    ),
                    onPressed: () {
                      if (isConnected) {
                        _showDisconnectDialog();
                      } else {
                        _showBluetoothPrinterDialog();
                      }
                    },
                    tooltip: isConnected 
                        ? 'Connected to ${_printerService.connectedDeviceName}' 
                        : 'Connect Bluetooth Printer',
                  ),
                ],
              );
            },
          ),
          // Theme Toggle
          BlocBuilder<AppBloc, AppState>(
            builder: (context, state) {
              if (state is AppReady) {
                return IconButton(
                  icon: Icon(state.isDarkMode ? Icons.light_mode : Icons.dark_mode),
                  onPressed: () {
                    context.read<AppBloc>().add(AppThemeChanged(!state.isDarkMode));
                  },
                );
              }
              return SizedBox.shrink();
            },
          ),
        ],
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<StickerBloc, StickerState>(
            listener: (context, state) {
              if (state is StickerError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.red,
                    action: SnackBarAction(
                      label: 'Retry',
                      onPressed: () {
                        context.read<StickerBloc>().add(StickerFormInitialized());
                      },
                    ),
                  ),
                );
              } else if (state is StickerSuccess) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.green,
                  ),
                );
              } else if (state is StickerFormSubmitted) {
                _showStickerPreview(context, state.generatedStickers);
              }
            },
          ),
          // Listen to barcode events
          BlocListener<BarcodeBloc, BarcodeState>(
            listener: (context, state) {
              if (state is BarcodeDetectedState && state.isValid) {
                // Update AWB field when barcode is scanned
                _awbController.text = state.scannedBarcode.code;
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('AWB Number scanned: ${state.scannedBarcode.code}'),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 2),
                    behavior: SnackBarBehavior.fixed,
                  ),
                );
              }
            },
          ),
        ],
        child: BlocBuilder<StickerBloc, StickerState>(
          builder: (context, state) {
            if (state is StickerLoading) {
              return Center(child: CircularProgressIndicator());
            }
            
            if (state is StickerFormReady) {
              return _buildForm(context, state);
            }
            
            return Center(child: Text('Initializing...'));
          },
        ),
      ),
      // Quick Access FAB
      floatingActionButton: BlocBuilder<StickerBloc, StickerState>(
        builder: (context, state) {
          if (state is StickerFormReady && state.isValid && !state.isSubmitting) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton(
                  heroTag: 'print',
                  onPressed: _printStickers,
                  child: Icon(Icons.print),
                  tooltip: 'Print Stickers',
                ),
                SizedBox(width: 16),
                FloatingActionButton.extended(
                  heroTag: 'generate',
                  onPressed: () {
                    context.read<StickerBloc>().add(SubmitForm());
                  },
                  label: Text('Generate'),
                  icon: Icon(Icons.preview),
                ),
              ],
            );
          }
          return SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context, StickerFormReady state) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Recent Stickers Section
            if (state.recentStickers.isNotEmpty) ...[
              Text(
                'Recent Stickers',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SizedBox(height: 8),
              Container(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.recentStickers.length,
                  itemBuilder: (context, index) {
                    final sticker = state.recentStickers[index];
                    return Card(
                      child: InkWell(
                        onTap: () => _loadRecentSticker(sticker),
                        child: Container(
                          width: 120,
                          padding: EdgeInsets.all(8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                sticker.awbNumber,
                                style: TextStyle(fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${sticker.weight}kg',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${sticker.itemCount} items',
                                style: TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 16),
            ],

            // AWB Number Field with Enhanced Scanner Integration
            TextFormField(
              controller: _awbController,
              decoration: InputDecoration(
                labelText: 'AWB Number *',
                border: OutlineInputBorder(),
                errorText: state.fieldErrors['awbNumber'],
                prefixIcon: Icon(Icons.local_shipping),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Scanner button
                    IconButton(
                      icon: Icon(Icons.qr_code_scanner),
                      onPressed: _openBarcodeScanner,
                      tooltip: 'Scan Barcode',
                    ),
                    // Clear button
                    if (_awbController.text.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          _awbController.clear();
                          context.read<StickerBloc>().add(AwbNumberChanged(''));
                        },
                      ),
                  ],
                ),
              ),
              onChanged: (value) {
                context.read<StickerBloc>().add(AwbNumberChanged(value));
              },
            ),
            SizedBox(height: 16),

            // From Location Field with Pincode Search
            PincodeSearchField(
              label: 'From Location *',
              initialValue: _fromController.text,
              errorText: state.fieldErrors['fromLocation'],
              prefixIcon: Icons.location_on,
              onLocationSelected: (location) {
                if (location != null) {
                  _fromController.text = location.pincode;
                  context.read<StickerBloc>().add(FromLocationChanged(location.pincode));
                } else {
                  _fromController.clear();
                  context.read<StickerBloc>().add(FromLocationChanged(''));
                }
              },
            ),
            SizedBox(height: 16),

            // To Location Field with Pincode Search
            PincodeSearchField(
              label: 'To Location *',
              errorText: state.fieldErrors['toLocation'],
              prefixIcon: Icons.location_city,
              onLocationSelected: (location) {
                if (location != null) {
                  context.read<StickerBloc>().add(ToLocationChanged(location));
                } else {
                  context.read<StickerBloc>().add(ToLocationChanged(null));
                }
              },
            ),
            SizedBox(height: 16),

            // Weight and Item Count Row
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _weightController,
                    decoration: InputDecoration(
                      labelText: 'Weight (kg) *',
                      border: OutlineInputBorder(),
                      errorText: state.fieldErrors['weight'],
                      suffixText: 'kg',
                      prefixIcon: Icon(Icons.scale),
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      final weight = double.tryParse(value) ?? 0.0;
                      context.read<StickerBloc>().add(WeightChanged(weight));
                    },
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _itemCountController,
                    decoration: InputDecoration(
                      labelText: 'Items *',
                      border: OutlineInputBorder(),
                      errorText: state.fieldErrors['itemCount'],
                      prefixIcon: Icon(Icons.inventory),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      final count = int.tryParse(value) ?? 1;
                      context.read<StickerBloc>().add(ItemCountChanged(count));
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),

            // Sticker Numbers Display
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border.all(color: Colors.blue.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.confirmation_number, color: Colors.blue.shade700),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Generated Sticker Numbers (${state.stickerNumbers.length}):',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            Text(
                              'Numbers will be reserved only after printing',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.orange.shade600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          context.read<StickerBloc>().add(GenerateStickerNumber());
                        },
                        icon: Icon(Icons.refresh),
                        label: Text('Regenerate'),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  if (state.stickerNumbers.isNotEmpty)
                    Container(
                      constraints: BoxConstraints(maxHeight: 120),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: state.stickerNumbers.asMap().entries.map((entry) {
                            final index = entry.key;
                            final stickerNumber = entry.value;
                            return Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.blue.shade300),
                              ),
                              child: Text(
                                '${index + 1}. $stickerNumber',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    )
                  else
                    Text(
                      'Enter item count to generate sticker numbers',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      context.read<StickerBloc>().add(ResetForm());
                      _clearControllers();
                    },
                    icon: Icon(Icons.refresh),
                    label: Text('Reset'),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: state.isValid && !state.isSubmitting
                        ? () {
                            context.read<StickerBloc>().add(SubmitForm());
                          }
                        : null,
                    icon: state.isSubmitting
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.print),
                    label: Text('Generate'),
                  ),
                ),
              ],
            ),

            // Form Validation Status
            if (!state.isValid && state.fieldErrors.isNotEmpty) ...[
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade200),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Please fix the following errors:',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    ...state.fieldErrors.values
                        .where((error) => error != null)
                        .map((error) => Text(
                              '• $error',
                              style: TextStyle(color: Colors.red.shade700),
                            )),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openBarcodeScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BlocProvider.value(
          value: context.read<BarcodeBloc>(),
          child: BarcodeScannerWidget(
            onBarcodeScanned: (code) {
              // Code is already sent to StickerBloc via BarcodeBloc listener
              print('Barcode scanned: $code');
            },
          ),
        ),
        fullscreenDialog: true,
      ),
    );
  }

  void _loadRecentSticker(StickerData sticker) {
    _awbController.text = sticker.awbNumber;
    _fromController.text = sticker.fromLocation;
    _weightController.text = sticker.weight.toString();
    _itemCountController.text = sticker.itemCount.toString();

    // Send events to update bloc state
    context.read<StickerBloc>().add(AwbNumberChanged(sticker.awbNumber));
    context.read<StickerBloc>().add(FromLocationChanged(sticker.fromLocation));
    context.read<StickerBloc>().add(WeightChanged(sticker.weight));
    context.read<StickerBloc>().add(ItemCountChanged(sticker.itemCount));
  }

  void _showStickerPreview(BuildContext context, List<StickerData> stickers) {
    showDialog(
      context: context,
      builder: (context) => StickerPreviewDialog(stickers: stickers),
    );
  }

  void _showBluetoothPrinterDialog() {
    showDialog(
      context: context,
      builder: (context) => BluetoothPrinterDialog(
        onPrinterSelected: (device) {
          _printStickers();
        },
      ),
    );
  }

  void _showDisconnectDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Disconnect Printer'),
        content: Text('Are you sure you want to disconnect from ${_printerService.connectedDeviceName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await _printerService.disconnect();
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Disconnected from printer'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
            },
            child: Text('Disconnect'),
          ),
        ],
      ),
    );
  }

  Future<void> _printStickers() async {
    if (!_printerService.isConnected) {
      _showBluetoothPrinterDialog();
      return;
    }

    try {
      // Get current stickers from the form
      final currentState = context.read<StickerBloc>().state;
      if (currentState is StickerFormReady) {
        final stickers = await _generateStickersFromForm(currentState);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Printing ${stickers.length} stickers...'),
            backgroundColor: Colors.blue,
          ),
        );

        final success = await _printerService.printStickers(stickers, context);
        
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Stickers printed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          throw Exception('Printing failed');
        }
      }
    } catch (e) {
      String errorMessage = 'Printing failed: $e';
      
      if (e is PrinterException) {
        errorMessage = 'Printer Error: ${e.message}';
      } else if (e.toString().contains('Not connected')) {
        errorMessage = 'Please connect to a printer first';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _printStickers(),
          ),
        ),
      );
    }
  }

  Future<List<StickerData>> _generateStickersFromForm(StickerFormReady state) async {
    final stickers = <StickerData>[];

    for (int i = 0; i < state.itemCount; i++) {
      // Extract area name from FROM location (remove pincode part)
      String fromAreaName = state.fromLocation;
      if (fromAreaName.contains(' - ')) {
        fromAreaName = fromAreaName.split(' - ')[0]; // Get only the area name part
      }

      final sticker = StickerData(
        awbNumber: state.awbNumber,
        fromLocation: fromAreaName, // Use only area name
        toLocation: state.toLocation!.area, // Use only area name, not displayName
        weight: state.weight,
        stickerNumber: state.stickerNumbers[i],
        itemCount: state.itemCount,
        currentItem: i + 1,
        createdAt: DateTime.now(),
      );
      
      stickers.add(sticker);
    }

    return stickers;
  }

  void _clearControllers() {
    _awbController.clear();
    _fromController.text = 'BHIWANDI - 421302'; // Reset to default instead of clearing
    _weightController.clear();
    _itemCountController.text = '1';
  }

  Future<void> _testPrint() async {
    if (!_printerService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please connect to a printer first'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sending test print...'),
          backgroundColor: Colors.blue,
        ),
      );

      final success = await _printerService.testPrint();
      
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Test print successful!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Test print failed');
      }
    } catch (e) {
      String errorMessage = 'Test print failed: $e';
      
      if (e is PrinterException) {
        errorMessage = 'Printer Error: ${e.message}';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  void dispose() {
    _awbController.dispose();
    _fromController.dispose();
    _weightController.dispose();
    _itemCountController.dispose();
    super.dispose();
  }
}
