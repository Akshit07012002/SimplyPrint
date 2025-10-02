import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class TestCameraPermission extends StatefulWidget {
  const TestCameraPermission({super.key});

  @override
  State<TestCameraPermission> createState() => _TestCameraPermissionState();
}

class _TestCameraPermissionState extends State<TestCameraPermission> {
  String _status = 'Checking permission...';

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    try {
      final status = await Permission.camera.status;
      print('Camera permission status: $status');
      
      setState(() {
        _status = 'Current status: $status';
      });

      if (!status.isGranted) {
        print('Requesting camera permission...');
        final result = await Permission.camera.request();
        print('Permission request result: $result');
        
        setState(() {
          _status = 'Request result: $result';
        });
      }
    } catch (e) {
      print('Error: $e');
      setState(() {
        _status = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Permission Test'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.camera_alt,
              size: 64,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            Text(
              _status,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _checkPermission,
              child: const Text('Check Permission Again'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
