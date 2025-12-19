import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../domain/entities/mrz_result.dart';
import '../../domain/logic/mrz_parser.dart';

class OCRService {
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  Future<MRZResult?> processImage(InputImage inputImage) async {
    try {
      final recognizedText = await _textRecognizer.processImage(inputImage);
      return MRZParser.parse(recognizedText);
    } catch (e) {
      // Log error
      return null;
    }
  }

  void dispose() {
    _textRecognizer.close();
  }
}
