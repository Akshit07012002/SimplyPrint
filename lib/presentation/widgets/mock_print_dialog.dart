import 'package:flutter/material.dart';
import '../../data/models/sticker_data.dart';
import 'sticker_preview_widget.dart';

class MockPrintDialog extends StatefulWidget {
  final List<StickerData> stickers;

  const MockPrintDialog({
    super.key,
    required this.stickers,
  });

  @override
  State<MockPrintDialog> createState() => _MockPrintDialogState();
}

class _MockPrintDialogState extends State<MockPrintDialog>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  int _currentStickerIndex = 0;
  bool _isPrinting = false;
  List<bool> _printedStickers = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    _printedStickers = List.filled(widget.stickers.length, false);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _startPrinting() async {
    setState(() {
      _isPrinting = true;
    });

    for (int i = 0; i < widget.stickers.length; i++) {
      setState(() {
        _currentStickerIndex = i;
      });

      // Animate the sticker being "printed"
      await _animationController.forward();
      
      // Mark as printed
      setState(() {
        _printedStickers[i] = true;
      });

      // Reset animation for next sticker
      _animationController.reset();

      // Small delay between stickers
      if (i < widget.stickers.length - 1) {
        await Future.delayed(Duration(milliseconds: 800));
      }
    }

    setState(() {
      _isPrinting = false;
    });

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Successfully printed ${widget.stickers.length} stickers!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isPrinting ? Colors.orange.shade600 : Colors.blue.shade700,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isPrinting ? Icons.print : Icons.print_outlined,
                    color: Colors.white,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isPrinting
                          ? 'Printing ${_currentStickerIndex + 1}/${widget.stickers.length} stickers...'
                          : 'Mock Print Preview - ${widget.stickers.length} stickers',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (!_isPrinting)
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close, color: Colors.white),
                    ),
                ],
              ),
            ),

            // Progress indicator
            if (_isPrinting)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: LinearProgressIndicator(
                  value: (_currentStickerIndex + 1) / widget.stickers.length,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade600),
                ),
              ),

            // Sticker preview area
            Expanded(
              child: Container(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Current sticker preview
                    Expanded(
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _scaleAnimation,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _scaleAnimation.value,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: _printedStickers[_currentStickerIndex]
                                        ? Colors.green
                                        : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: _printedStickers[_currentStickerIndex]
                                      ? [
                                          BoxShadow(
                                            color: Colors.green.withOpacity(0.3),
                                            blurRadius: 8,
                                            spreadRadius: 2,
                                          ),
                                        ]
                                      : [],
                                ),
                                child: StickerPreviewWidget(
                                  sticker: widget.stickers[_currentStickerIndex],
                                  isSelected: true,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    SizedBox(height: 16),

                    // Sticker list
                    Container(
                      height: 80,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.stickers.length,
                        itemBuilder: (context, index) {
                          final sticker = widget.stickers[index];
                          final isPrinted = _printedStickers[index];
                          final isCurrent = index == _currentStickerIndex;

                          return Container(
                            width: 60,
                            margin: EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: isPrinted
                                    ? Colors.green
                                    : isCurrent
                                        ? Colors.orange
                                        : Colors.grey.shade300,
                                width: isCurrent ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              color: isPrinted
                                  ? Colors.green.shade50
                                  : isCurrent
                                      ? Colors.orange.shade50
                                      : Colors.white,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  isPrinted
                                      ? Icons.check_circle
                                      : isCurrent
                                          ? Icons.print
                                          : Icons.label,
                                  color: isPrinted
                                      ? Colors.green
                                      : isCurrent
                                          ? Colors.orange
                                          : Colors.grey.shade600,
                                  size: 20,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isPrinted
                                        ? Colors.green
                                        : isCurrent
                                            ? Colors.orange
                                            : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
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
                      onPressed: _isPrinting ? null : () => Navigator.pop(context),
                      child: Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isPrinting ? null : _startPrinting,
                      icon: Icon(Icons.print),
                      label: Text(_isPrinting ? 'Printing...' : 'Start Mock Print'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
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
