import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models/location_data.dart';
import '../../data/services/pincode_service.dart';

class PincodeSearchField extends StatefulWidget {
  final String label;
  final String? initialValue;
  final Function(LocationData?) onLocationSelected;
  final String? errorText;
  final IconData? prefixIcon;

  const PincodeSearchField({
    super.key,
    required this.label,
    this.initialValue,
    required this.onLocationSelected,
    this.errorText,
    this.prefixIcon,
  });

  @override
  State<PincodeSearchField> createState() => _PincodeSearchFieldState();
}

class _PincodeSearchFieldState extends State<PincodeSearchField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<LocationData> _suggestions = [];
  bool _isLoading = false;
  bool _showSuggestions = false;
  LocationData? _selectedLocation;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialValue ?? '';
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus && _controller.text.isNotEmpty) {
      _performSearch(_controller.text);
    } else {
      setState(() {
        _showSuggestions = false;
      });
    }
  }

  void _onTextChanged(String value) {
    // Cancel previous timer
    _debounceTimer?.cancel();
    
    // Set new timer for debounced search
    _debounceTimer = Timer(Duration(milliseconds: 500), () {
      if (mounted) {
        _performSearch(value);
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _showSuggestions = true;
    });

    try {
      final results = await PincodeService.searchPincodes(query);
      setState(() {
        _suggestions = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _suggestions = [];
        _isLoading = false;
      });
    }
  }

  void _selectLocation(LocationData location) {
    setState(() {
      _selectedLocation = location;
      _controller.text = location.displayName; // Show full area name instead of just pincode
      _showSuggestions = false;
    });
    widget.onLocationSelected(location);
    _focusNode.unfocus();
  }

  void _clearSelection() {
    setState(() {
      _selectedLocation = null;
      _controller.clear();
      _showSuggestions = false;
    });
    widget.onLocationSelected(null);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _controller,
          focusNode: _focusNode,
          decoration: InputDecoration(
            labelText: widget.label,
            border: OutlineInputBorder(),
            errorText: widget.errorText,
            prefixIcon: widget.prefixIcon != null ? Icon(widget.prefixIcon) : null,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoading)
                  Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (_controller.text.isNotEmpty && !_isLoading)
                  IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: _clearSelection,
                  ),
              ],
            ),
            hintText: 'Enter pincode or area name',
          ),
          keyboardType: TextInputType.text,
          inputFormatters: [
            LengthLimitingTextInputFormatter(50), // Allow longer text for area names
          ],
          onChanged: _onTextChanged,
          onTap: () {
            if (_controller.text.isNotEmpty && _suggestions.isEmpty) {
              _performSearch(_controller.text);
            }
          },
        ),
        
        // Suggestions dropdown
        if (_showSuggestions && _suggestions.isNotEmpty)
          Container(
            margin: EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                if (_isLoading)
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Searching...'),
                      ],
                    ),
                  )
                else
                  ..._suggestions.map((location) => ListTile(
                    dense: true,
                    title: Text(
                      location.pincode,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(location.area),
                    onTap: () => _selectLocation(location),
                    leading: Icon(Icons.location_on, size: 20),
                  )),
              ],
            ),
          ),
        
        // Selected location display
        if (_selectedLocation != null && !_showSuggestions)
          Container(
            margin: EdgeInsets.only(top: 8),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              border: Border.all(color: Colors.blue.shade200),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.blue.shade700, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selected: ${_selectedLocation!.pincode}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                      Text(
                        _selectedLocation!.area,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit, size: 20),
                  onPressed: () {
                    _focusNode.requestFocus();
                    _performSearch(_controller.text);
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}

