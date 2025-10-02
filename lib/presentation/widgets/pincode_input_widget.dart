import 'package:flutter/material.dart';
import '../../data/services/pincode_service.dart';
import '../../data/models/location_data.dart';

class PincodeInputWidget extends StatefulWidget {
  final String label;
  final String? initialValue;
  final Function(LocationData?) onLocationSelected;
  final String? Function(String?)? validator;

  const PincodeInputWidget({
    Key? key,
    required this.label,
    this.initialValue,
    required this.onLocationSelected,
    this.validator,
  }) : super(key: key);

  @override
  _PincodeInputWidgetState createState() => _PincodeInputWidgetState();
}

class _PincodeInputWidgetState extends State<PincodeInputWidget> {
  final TextEditingController _pincodeController = TextEditingController();
  LocationData? _selectedLocation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _pincodeController.text = widget.initialValue!;
      _lookupPincode(widget.initialValue!);
    }
  }

  @override
  void dispose() {
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _lookupPincode(String pincode) async {
    if (pincode.trim().isEmpty) {
      setState(() {
        _selectedLocation = null;
        _isLoading = false;
      });
      widget.onLocationSelected(null);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final location = await PincodeService.getLocationByPincode(pincode);
      setState(() {
        _selectedLocation = location;
        _isLoading = false;
      });
      widget.onLocationSelected(location);
    } catch (e) {
      setState(() {
        _selectedLocation = null;
        _isLoading = false;
      });
      widget.onLocationSelected(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Pincode Input Field
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: _pincodeController,
            decoration: InputDecoration(
              labelText: widget.label,
              border: OutlineInputBorder(),
              suffixIcon: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Icon(Icons.search),
            ),
            keyboardType: TextInputType.number,
            maxLength: 6,
            onChanged: (value) {
              if (value.length == 6) {
                _lookupPincode(value);
              } else if (value.isEmpty) {
                setState(() {
                  _selectedLocation = null;
                });
                widget.onLocationSelected(null);
              }
            },
            validator: widget.validator,
          ),
        ),
        SizedBox(width: 16),
        // Area Display
        Expanded(
          flex: 3,
          child: Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
              color: _selectedLocation != null 
                  ? Colors.green.shade50 
                  : Colors.grey.shade50,
            ),
            child: _selectedLocation != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Area:',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _selectedLocation!.area,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.green.shade700,
                        ),
                      ),
                      Text(
                        'Pincode: ${_selectedLocation!.pincode}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  )
                : Text(
                    _isLoading ? 'Looking up...' : 'Enter pincode to see area',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
