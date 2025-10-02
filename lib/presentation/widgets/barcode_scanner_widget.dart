import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../bloc/barcode/barcode_bloc.dart';
import '../bloc/barcode/barcode_event.dart';
import '../bloc/barcode/barcode_state.dart';
import '../bloc/sticker/sticker_bloc.dart';
import '../bloc/sticker/sticker_event.dart';

class BarcodeScannerWidget extends StatefulWidget {
  final VoidCallback? onClose;
  final Function(String)? onBarcodeScanned;

  const BarcodeScannerWidget({
    super.key,
    this.onClose,
    this.onBarcodeScanned,
  });

  @override
  State<BarcodeScannerWidget> createState() => _BarcodeScannerWidgetState();
}

class _BarcodeScannerWidgetState extends State<BarcodeScannerWidget>
    with WidgetsBindingObserver {
  MobileScannerController? _controller;
  bool _isPermissionGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeScanner();
  }

  Future<void> _initializeScanner() async {
    await _checkCameraPermission();
    
    if (_isPermissionGranted) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        detectionTimeoutMs: 1000,
        returnImage: false,
      );
      
      context.read<BarcodeBloc>().add(StartScanning());
    }
  }

  Future<void> _checkCameraPermission() async {
    try {
      final status = await Permission.camera.status;
      print('Camera permission status: $status');
      
      if (status.isGranted) {
        setState(() => _isPermissionGranted = true);
        print('Camera permission granted');
        // Re-initialize scanner if permission is now granted
        if (_controller == null) {
          _controller = MobileScannerController(
            detectionSpeed: DetectionSpeed.noDuplicates,
            detectionTimeoutMs: 1000,
            returnImage: false,
          );
          context.read<BarcodeBloc>().add(StartScanning());
        }
      } else if (status.isDenied) {
        print('Camera permission denied, requesting...');
        final result = await Permission.camera.request();
        print('Camera permission request result: $result');
        setState(() => _isPermissionGranted = result.isGranted);
        
        if (result.isGranted) {
          // Initialize scanner after permission is granted
          _controller = MobileScannerController(
            detectionSpeed: DetectionSpeed.noDuplicates,
            detectionTimeoutMs: 1000,
            returnImage: false,
          );
          context.read<BarcodeBloc>().add(StartScanning());
        }
      } else if (status.isPermanentlyDenied) {
        print('Camera permission permanently denied - user must enable in Settings');
        setState(() => _isPermissionGranted = false);
        // Show a helpful message to the user
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Camera permission permanently denied. Please enable it in Settings.'),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
              duration: Duration(seconds: 5),
            ),
          );
        }
      } else {
        print('Camera permission status unknown: $status');
        setState(() => _isPermissionGranted = false);
      }
    } catch (e) {
      print('Error checking camera permission: $e');
      setState(() => _isPermissionGranted = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isPermissionGranted) {
      return _buildPermissionDeniedView();
    }

    return BlocListener<BarcodeBloc, BarcodeState>(
      listener: (context, state) {
        if (state is BarcodeDetectedState) {
          if (state.isValid) {
            // Send scanned code to sticker bloc
            context.read<StickerBloc>().add(
              AwbNumberChanged(state.scannedBarcode.code),
            );
            
            // Callback to parent widget
            widget.onBarcodeScanned?.call(state.scannedBarcode.code);
            
            // Show success feedback
            _showScanResult(state.scannedBarcode.code, true);
          } else {
            // Show error feedback
            _showScanResult(
              state.scannedBarcode.code, 
              false, 
              state.validationMessage,
            );
          }
        } else if (state is BarcodeError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _buildScanner(),
            _buildOverlay(),
            _buildControls(),
            _buildCloseButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildScanner() {
    return BlocBuilder<BarcodeBloc, BarcodeState>(
      builder: (context, state) {
        return MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            final List<Barcode> barcodes = capture.barcodes;
            for (final barcode in barcodes) {
              if (barcode.rawValue != null) {
                // Process barcode detection
                final currentState = context.read<BarcodeBloc>().state;
                if (currentState is BarcodeScanning || currentState is BarcodeDetectedState) {
                  context.read<BarcodeBloc>().add(
                    BarcodeDetected(
                      code: barcode.rawValue!,
                      format: barcode.format,
                    ),
                  );
                  break; // Only process first valid barcode
                }
              }
            }
          },
        );
      },
    );
  }

  Widget _buildOverlay() {
    return Container(
      decoration: ShapeDecoration(
        shape: BarcodeScannerOverlayShape(
          borderColor: Colors.white,
          borderRadius: 16,
          borderLength: 32,
          borderWidth: 4,
          cutOutSize: MediaQuery.of(context).size.width * 0.7,
        ),
      ),
    );
  }

  Widget _buildControls() {
    return BlocBuilder<BarcodeBloc, BarcodeState>(
      builder: (context, state) {
        bool isFlashlightOn = false;
        bool isBackCamera = true;
        
        if (state is BarcodeScanning) {
          isFlashlightOn = state.isFlashlightOn;
          isBackCamera = state.isBackCamera;
        } else if (state is BarcodeScanningPaused) {
          isFlashlightOn = state.isFlashlightOn;
          isBackCamera = state.isBackCamera;
        }

        return Positioned(
          bottom: 100,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Flashlight toggle
              _buildControlButton(
                icon: isFlashlightOn ? Icons.flash_on : Icons.flash_off,
                label: 'Flash',
                onPressed: () {
                  context.read<BarcodeBloc>().add(ToggleFlashlight());
                  _controller?.toggleTorch();
                },
              ),
              
              // Camera switch
              _buildControlButton(
                icon: Icons.flip_camera_ios,
                label: 'Switch',
                onPressed: () {
                  context.read<BarcodeBloc>().add(SwitchCamera());
                  _controller?.switchCamera();
                },
              ),
              
              // Manual input
              _buildControlButton(
                icon: Icons.keyboard,
                label: 'Manual',
                onPressed: _showManualInputDialog,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.black54,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 28),
            onPressed: onPressed,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildCloseButton() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      right: 16,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black54,
          shape: BoxShape.circle,
        ),
        child: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: () {
            widget.onClose?.call();
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Widget _buildPermissionDeniedView() {
    return Scaffold(
        appBar: AppBar(
          title: Text('Camera Permission Required'),
          leading: IconButton(
            icon: Icon(Icons.close),
            onPressed: () {
              widget.onClose?.call();
              Navigator.of(context).pop();
            },
          ),
        ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.camera_alt_outlined,
                size: 64,
                color: Colors.grey,
              ),
              SizedBox(height: 24),
              Text(
                'Camera access is required to scan barcodes',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),
              Text(
                'Please grant camera permission in your device settings to use the barcode scanner.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24),
              Text(
                'Alternative: You can manually enter the AWB number below.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      await _checkCameraPermission();
                    },
                    child: Text('Retry'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      await openAppSettings();
                    },
                    child: Text('Open Settings'),
                  ),
                ],
              ),
              SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _showManualInputDialog,
                icon: Icon(Icons.keyboard),
                label: Text('Enter Manually'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showScanResult(String code, bool isValid, [String? message]) {
    final color = isValid ? Colors.green : Colors.red;
    final icon = isValid ? Icons.check_circle : Icons.error;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isValid ? 'Barcode scanned successfully!' : 'Invalid barcode',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text('Code: $code'),
                  if (message != null) Text(message),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.fixed,
      ),
    );

    // Auto-close on successful scan
    if (isValid) {
      Future.delayed(Duration(milliseconds: 1500), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    }
  }

  void _showManualInputDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Enter AWB Number'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'AWB Number',
            hintText: 'Enter 10-15 digit number',
          ),
          keyboardType: TextInputType.number,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                context.read<BarcodeBloc>().add(
                  BarcodeDetected(
                    code: controller.text,
                    format: BarcodeFormat.unknown,
                  ),
                );
                Navigator.pop(context); // Close dialog
                // Let the auto-close handle scanner navigation
              }
            },
            child: Text('Submit'),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !mounted) return;

    switch (state) {
      case AppLifecycleState.resumed:
        context.read<BarcodeBloc>().add(ResumeScanning());
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        context.read<BarcodeBloc>().add(PauseScanning());
        break;
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_isPermissionGranted) {
      _controller?.dispose();
    }
    super.dispose();
  }
}

// Custom overlay shape for scanner
class BarcodeScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  const BarcodeScannerOverlayShape({
    this.borderColor = Colors.white,
    this.borderWidth = 3.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
  });

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(10);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path _getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top + borderRadius)
        ..quadraticBezierTo(rect.left, rect.top, rect.left + borderRadius, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return _getLeftTopPath(rect)
      ..lineTo(rect.right, rect.bottom)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final borderWidthSize = width / 2;
    final height = rect.height;
    final borderHeightSize = height / 2;
    final cutOutWidth = cutOutSize < width ? cutOutSize : width - borderWidth;
    final cutOutHeight = cutOutSize < height ? cutOutSize : height - borderWidth;

    final cutOutRect = Rect.fromLTWH(
      rect.left + (width - cutOutWidth) / 2 + borderWidth,
      rect.top + (height - cutOutHeight) / 2 + borderWidth,
      cutOutWidth - borderWidth * 2,
      cutOutHeight - borderWidth * 2,
    );

    final outerRect = Path()..addRect(rect);
    final innerRect = Path()..addRRect(RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius)));

    final overlayPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    canvas.clipPath(Path.combine(PathOperation.difference, outerRect, innerRect));
    canvas.drawPaint(overlayPaint);

    // Draw corner borders
    canvas.clipRect(rect);
    
    // Top-left corner
    canvas.drawPath(
      Path()
        ..moveTo(cutOutRect.left, cutOutRect.top + borderLength)
        ..lineTo(cutOutRect.left, cutOutRect.top + borderRadius)
        ..quadraticBezierTo(cutOutRect.left, cutOutRect.top, cutOutRect.left + borderRadius, cutOutRect.top)
        ..lineTo(cutOutRect.left + borderLength, cutOutRect.top),
      borderPaint,
    );

    // Top-right corner
    canvas.drawPath(
      Path()
        ..moveTo(cutOutRect.right - borderLength, cutOutRect.top)
        ..lineTo(cutOutRect.right - borderRadius, cutOutRect.top)
        ..quadraticBezierTo(cutOutRect.right, cutOutRect.top, cutOutRect.right, cutOutRect.top + borderRadius)
        ..lineTo(cutOutRect.right, cutOutRect.top + borderLength),
      borderPaint,
    );

    // Bottom-left corner
    canvas.drawPath(
      Path()
        ..moveTo(cutOutRect.left, cutOutRect.bottom - borderLength)
        ..lineTo(cutOutRect.left, cutOutRect.bottom - borderRadius)
        ..quadraticBezierTo(cutOutRect.left, cutOutRect.bottom, cutOutRect.left + borderRadius, cutOutRect.bottom)
        ..lineTo(cutOutRect.left + borderLength, cutOutRect.bottom),
      borderPaint,
    );

    // Bottom-right corner
    canvas.drawPath(
      Path()
        ..moveTo(cutOutRect.right - borderLength, cutOutRect.bottom)
        ..lineTo(cutOutRect.right - borderRadius, cutOutRect.bottom)
        ..quadraticBezierTo(cutOutRect.right, cutOutRect.bottom, cutOutRect.right, cutOutRect.bottom - borderRadius)
        ..lineTo(cutOutRect.right, cutOutRect.bottom - borderLength),
      borderPaint,
    );
  }

  @override
  ShapeBorder scale(double t) {
    return BarcodeScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
    );
  }
}
