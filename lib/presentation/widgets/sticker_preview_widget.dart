import 'package:flutter/material.dart';
import '../../data/models/sticker_data.dart';
import 'sticker_barcode_widget.dart';

class StickerPreviewWidget extends StatelessWidget {
  final StickerData sticker;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onPrint;

  const StickerPreviewWidget({
    super.key,
    required this.sticker,
    this.isSelected = false,
    this.onTap,
    this.onPrint,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
        width: 200, // 2 inches equivalent
        height: 140, // Further increased height to prevent overflow
            color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row - AWB and Item count side by side
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // AWB Number - Top left
                        Expanded(
                          child: _buildCriticalField('AWB', sticker.awbNumber),
                        ),
                        SizedBox(width: 8),
                        // Item Count - Top right corner
                        _buildInfoField('ITEM', '${sticker.currentItem}/${sticker.itemCount}'),
                      ],
                    ),
                    
                    SizedBox(height: 4),
                    
                    // Main content - Single column layout with inline format
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // From Location (inline format)
                          _buildInlineField('FROM', sticker.fromLocation, isCritical: true),
                          SizedBox(height: 2),
                          
                          // To Location (inline format)
                          _buildInlineField('TO', sticker.toLocation, isCritical: true),
                          SizedBox(height: 2),
                          
                          // Weight (inline format)
                          _buildInlineField('WEIGHT', '${sticker.weight}kg', isCritical: false),
                        ],
                      ),
                    ),
                    
                    // Bottom row - Sticker number and barcode
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Sticker number
                          Expanded(
                            child: Text(
                              sticker.stickerNumber,
                              style: TextStyle(
                                fontSize: 7,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.left,
                            ),
                          ),
                          // Barcode (smaller)
                          StickerBarcodeWidget(
                            stickerNumber: sticker.stickerNumber,
                            width: 50,
                            height: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ),
        ),
      ),
    );
  }

  Widget _buildInlineField(String label, String value, {bool isCritical = false}) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: isCritical ? 8 : 7,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
            letterSpacing: 0.3,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: isCritical ? 10 : 9,
              fontWeight: isCritical ? FontWeight.bold : FontWeight.w500,
              color: Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildCriticalField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 6,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
            letterSpacing: 0.3,
          ),
        ),
        SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            letterSpacing: 0.2,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
          softWrap: true,
        ),
      ],
    );
  }

  Widget _buildInfoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 6,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
            letterSpacing: 0.3,
          ),
        ),
        SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
          softWrap: true,
        ),
      ],
    );
  }

  String _formatDate(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
  }
}

class StickerPreviewDialog extends StatefulWidget {
  final List<StickerData> stickers;

  const StickerPreviewDialog({
    super.key,
    required this.stickers,
  });

  @override
  State<StickerPreviewDialog> createState() => _StickerPreviewDialogState();
}

class _StickerPreviewDialogState extends State<StickerPreviewDialog> {
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.local_shipping, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Generated ${widget.stickers.length} Shipping Labels',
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
            
            // Preview area
            Expanded(
              child: Container(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Sticker counter
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        'Label ${selectedIndex + 1} of ${widget.stickers.length}',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 16),
                    
                    // Sticker preview - Landscape layout
                    Expanded(
                      child: Center(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300, width: 2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: StickerPreviewWidget(
                            sticker: widget.stickers[selectedIndex],
                            isSelected: true,
                          ),
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 16),
                    
                    // Navigation buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton.icon(
                          onPressed: selectedIndex > 0
                              ? () => setState(() => selectedIndex--)
                              : null,
                          icon: Icon(Icons.chevron_left),
                          label: Text('Previous'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade600,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: selectedIndex < widget.stickers.length - 1
                              ? () => setState(() => selectedIndex++)
                              : null,
                          icon: Icon(Icons.chevron_right),
                          label: Text('Next'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade600,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            // Action buttons
            Container(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Close'),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        // TODO: Implement print all functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Printing ${widget.stickers.length} shipping labels...'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: Icon(Icons.print),
                      label: Text('Print All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade800,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
