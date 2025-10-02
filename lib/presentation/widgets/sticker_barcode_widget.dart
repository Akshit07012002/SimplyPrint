import 'package:flutter/material.dart';
// import 'package:barcode_widget/barcode_widget.dart';

class StickerBarcodeWidget extends StatelessWidget {
  final String stickerNumber;
  final double? width;
  final double? height;

  const StickerBarcodeWidget({
    Key? key,
    required this.stickerNumber,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Temporary fallback until barcode_widget package is properly installed
    return Container(
      width: width ?? 50,
      height: height ?? 16,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black, width: 0.5),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Center(
        child: Text(
          'BARCODE',
          style: TextStyle(
            fontSize: 6,
            color: Colors.black,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
