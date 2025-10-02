import 'package:equatable/equatable.dart';

class LocationData extends Equatable {
  final String pincode;
  final String area;
//   final String city;
//   final String state;

  const LocationData({
    required this.pincode,
    required this.area,
    // required this.city,
    // required this.state,
  });

  factory LocationData.fromCsv(List<String> csvRow) {
    return LocationData(
      pincode: csvRow[0].trim(),
      area: csvRow[1].trim(),
    //   city: csvRow[2].trim(),
    //   state: csvRow[3].trim(),
    );
  }

  String get displayName => '$area - $pincode';
  String get fullAddress => '$area - $pincode';

  @override
  List<Object?> get props => [pincode, area];
}
