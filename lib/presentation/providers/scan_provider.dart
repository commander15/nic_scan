import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../domain/entities/mrz_result.dart';
import '../../data/services/ocr_service.dart';
import '../../data/repositories/scan_repository.dart';

class ScanProvider extends ChangeNotifier {
  final OCRService _ocrService;
  final ScanRepository _scanRepository;

  bool _isProcessing = false;
  MRZResult? _lastResult;
  String? _uploadStatusMessage;
  bool _uploadSuccess = false;

  ScanProvider(this._ocrService, this._scanRepository);

  bool get isProcessing => _isProcessing;
  MRZResult? get lastResult => _lastResult;
  String? get uploadStatusMessage => _uploadStatusMessage;
  bool get uploadSuccess => _uploadSuccess;

  void clearResult() {
    _lastResult = null;
    _uploadStatusMessage = null;
    _uploadSuccess = false;
    notifyListeners();
  }

  Future<MRZResult?> processImage(InputImage image) async {
    if (_isProcessing) return null;
    _isProcessing = true;
    notifyListeners();

    try {
      final result = await _ocrService.processImage(image);
      if (result != null) {
        _lastResult = result;
      }
      return result;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<void> submitResult(String url) async {
    if (_lastResult == null) return;
    _isProcessing = true;
    notifyListeners();

    try {
      final response = await _scanRepository.submitScan(_lastResult!, url);
      _uploadSuccess = response.success;
      _uploadStatusMessage = response.message;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }
}
