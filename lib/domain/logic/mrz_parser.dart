import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../entities/document_type.dart';
import '../entities/mrz_result.dart';
import 'checksum_calculator.dart';

class MRZParser {
  static MRZResult? parse(RecognizedText recognizedText) {
    final lines = _extractPotentialMRZLines(recognizedText);

    if (lines.length == 3) {
      // Potentially TD-1
      return _parseTD1(lines);
    } else if (lines.length == 2) {
      // Potentially TD-2
      return _parseTD2(lines);
    }

    // Fallback: try to find loose lines if not perfectly grouped
    return null;
  }

  static List<String> _extractPotentialMRZLines(RecognizedText text) {
    // Filter lines that look like MRZ:
    // - Mostly uppercase + digits + '<'
    // - Length constraints (TD1: 30, TD2: 36, TD3: 44 - though TD3 not requested, good to know)
    // Relaxed length check due to OCR noise (+- 2 chars)
    final candidates = <String>[];
    for (var block in text.blocks) {
      for (var line in block.lines) {
        final clean = line.text.replaceAll(' ', '').toUpperCase();
        if (clean.length >= 28 && clean.length <= 46) {
          // Basic char check: A-Z, 0-9, <
          if (RegExp(r'^[A-Z0-9<]+$').hasMatch(clean)) {
            candidates.add(clean);
          }
        }
      }
    }
    return candidates;
  }

  static MRZResult? _parseTD1(List<String> lines) {
    // TD-1: 3 lines, 30 chars
    // L1: Document Code (2), Country (3), Doc Num (9), Check(1), Optional(15)
    // L2: DoB (6), Check(1), Sex(1), Expiry(6), Check(1), Nationality(3), Optional(11), Check(1)
    // L3: Name (30)

    // Sort lines? Usually appearing in order.
    // We assume they are ordered top-down.

    var l1 = lines[0];
    var l2 = lines[1];
    var l3 = lines[2];

    // Align lengths
    if (l1.length != 30 || l2.length != 30 || l3.length != 30) return null;

    // final docTypeStr = l1.substring(0, 2); // 'I', 'A', 'C'
    // final issuer = l1.substring(2, 5);
    final docType = l1.substring(0, 2);
    final docCountry = l1.substring(2, 5);
    final docNum = l1.substring(5, 14);
    final docNumCheck = l1.substring(14, 15);
    final opt1 = l1.substring(15, 30);

    final dob = l2.substring(0, 6);
    final dobCheck = l2.substring(6, 7);
    final sex = l2.substring(7, 8);
    final expiry = l2.substring(8, 14);
    final expiryCheck = l2.substring(14, 15);
    final nationality = l2.substring(15, 18);
    final opt2 = l2.substring(18, 29);
    final compositeCheck = l2.substring(29, 30);

    final names = l3;

    // Validation
    final validDocNum = ChecksumCalculator.validate(docNum, docNumCheck);
    final validDob = ChecksumCalculator.validate(dob, dobCheck);
    final validExpiry = ChecksumCalculator.validate(expiry, expiryCheck);

    // Composite check for TD1 is tricky, often over specific fields.
    // Usually over data in L1 and L2.
    // Construct data string for composite check:
    // value(docNum) + check + value(opt1) + value(dob) + check + value(expiry) + check + value(opt2)
    // But let's simplify for now or follow standard.
    // ICAO 9303 Part 5:
    // Composite check digit over: L1(5-30) + L2(0-7) + L2(8-15) + L2(18-29)
    final compositeData =
        l1.substring(5, 30) +
        l2.substring(0, 7) +
        l2.substring(8, 15) +
        l2.substring(18, 29);
    final validComposite = ChecksumCalculator.validate(
      compositeData,
      compositeCheck,
    );

    return MRZResult(
      format: MRZFormat.td1,
      documentType: docType.replaceAll('<', ''),
      documentCountry: docCountry.replaceAll('<', ''),
      documentNumber: docNum.replaceAll('<', ''),
      nationality: nationality.replaceAll('<', ''),
      surname: _extractSurname(names),
      givenNames: _extractGivenNames(names),
      dateOfBirth: _extractDate(dob),
      sex: sex,
      dateOfExpiry: _extractDate(expiry),
      optionalData: opt1.replaceAll('<', ''),
      optionalData2: opt2.replaceAll('<', ''),
      rawMRZ: '$l1\n$l2\n$l3',
      isDocumentNumberValid: validDocNum,
      isDateOfBirthValid: validDob,
      isDateOfExpiryValid: validExpiry,
      isCompositeValid: validComposite,
    );
  }

  static MRZResult? _parseTD2(List<String> lines) {
    // TD-2: 2 lines, 36 chars
    // L1: Doc code(2), Issuer(3), Name(31)
    // L2: DocNum(9), Check(1), Nat(3), Dob(6), Check(1), Sex(1), Expiry(6), Check(1), Opt(7), Composite(1)

    var l1 = lines[0];
    var l2 = lines[1];

    if (l1.length != 36 || l2.length != 36) return null;

    final names = l1.substring(5);

    final docNum = l2.substring(0, 9);
    final docNumCheck = l2.substring(9, 10);
    final nat = l2.substring(10, 13);
    final dob = l2.substring(13, 19);
    final dobCheck = l2.substring(19, 20);
    final sex = l2.substring(20, 21);
    final expiry = l2.substring(21, 27);
    final expiryCheck = l2.substring(27, 28);
    final opt = l2.substring(28, 35); // length 7
    final compositeCheck = l2.substring(35, 36);

    final validDocNum = ChecksumCalculator.validate(docNum, docNumCheck);
    final validDob = ChecksumCalculator.validate(dob, dobCheck);
    final validExpiry = ChecksumCalculator.validate(expiry, expiryCheck);

    // Composite over DocNum+Check + Dob+Check + Expiry+Check + Opt
    final compositeData =
        l2.substring(0, 10) +
        l2.substring(13, 20) +
        l2.substring(21, 28) +
        l2.substring(28, 35);
    final validComposite = ChecksumCalculator.validate(
      compositeData,
      compositeCheck,
    );

    return MRZResult(
      format: MRZFormat.td2,
      documentNumber: docNum.replaceAll('<', ''),
      nationality: nat.replaceAll('<', ''),
      surname: _extractSurname(names),
      givenNames: _extractGivenNames(names),
      dateOfBirth: _extractDate(dob),
      sex: sex,
      dateOfExpiry: _extractDate(expiry),
      optionalData: opt.replaceAll('<', ''),
      rawMRZ: '$l1\n$l2',
      isDocumentNumberValid: validDocNum,
      isDateOfBirthValid: validDob,
      isDateOfExpiryValid: validExpiry,
      isCompositeValid: validComposite,
    );
  }

  static String _extractSurname(String namesField) {
    // Surname << Given Names
    final parts = namesField.split('<<');
    if (parts.isNotEmpty) {
      return parts[0].replaceAll('<', ' ').trim();
    }
    return '';
  }

  static String _extractGivenNames(String namesField) {
    final parts = namesField.split('<<');
    if (parts.length > 1) {
      return parts.sublist(1).join(' ').replaceAll('<', ' ').trim();
    }
    return '';
  }

  static DateTime _extractDate(String datesField, {bool? future}) {
    if (datesField.length < 6) return DateTime(0, 0, 0);

    final year = int.parse(datesField.substring(0, 2));
    final month = int.parse(datesField.substring(2, 4));
    final day = int.parse(datesField.substring(4, 6));

    final yearBase = 40;
    final baseYear = (future == null
        ? (year < yearBase ? 2000 : 1900)
        : (future ? 2000 : 1900));
    return DateTime(baseYear + year, month, day);
  }
}
