import 'package:equatable/equatable.dart';
import 'package:nic_scan/domain/entities/document_type.dart';

class MRZResult extends Equatable {
  final MRZFormat format;
  final String? documentType;
  final String? documentCountry;
  final String documentNumber;
  final String nationality;
  final String surname;
  final String givenNames;
  final DateTime dateOfBirth;
  final String sex;
  final DateTime dateOfExpiry;
  final String optionalData;
  final String? optionalData2;
  final String rawMRZ;
  final bool isDocumentNumberValid;
  final bool isDateOfBirthValid;
  final bool isDateOfExpiryValid;
  final bool isCompositeValid; // For TD-1 usually, or general check

  const MRZResult({
    required this.format,
    this.documentType,
    this.documentCountry,
    required this.documentNumber,
    required this.nationality,
    required this.surname,
    required this.givenNames,
    required this.dateOfBirth,
    required this.sex,
    required this.dateOfExpiry,
    required this.optionalData,
    this.optionalData2,
    required this.rawMRZ,
    required this.isDocumentNumberValid,
    required this.isDateOfBirthValid,
    required this.isDateOfExpiryValid,
    required this.isCompositeValid,
  });

  @override
  List<Object?> get props => [
    documentType,
    documentNumber,
    nationality,
    surname,
    givenNames,
    dateOfBirth,
    sex,
    dateOfExpiry,
    optionalData,
    rawMRZ,
    isDocumentNumberValid,
    isDateOfBirthValid,
    isDateOfExpiryValid,
    isCompositeValid,
  ];

  String toText() {
    return "Format: ${format.name.toUpperCase()}\n"
        "Document Type: $documentType\n"
        "Document Country: $documentCountry\n"
        "Document Number: $documentNumber\n"
        "Nationality: $nationality\n"
        "Surname: $surname\n"
        "Given Names: $givenNames\n"
        "Date of Birth: $dateOfBirth\n"
        "Sex: $sex\n"
        "Date of Expiry: $dateOfExpiry\n"
        "Optional Data: $optionalData\n"
        "Optional Data 2: $optionalData2\n";
  }

  Map<String, dynamic> toJson() {
    return {
      'resultType': format.name.toUpperCase(),
      'documentType': documentType,
      'documentNumber': documentNumber,
      'nationality': nationality,
      'surname': surname,
      'givenNames': givenNames,
      'dateOfBirth': dateOfBirth,
      'sex': sex,
      'dateOfExpiry': dateOfExpiry,
      'optionalData': optionalData,
      'isValid': isCompositeValid, // Simplified
    };
  }
}
