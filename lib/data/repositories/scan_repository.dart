import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/entities/mrz_result.dart';

class ScanRepository {
  Future<ScanResponse> submitScan(MRZResult result, String url) async {
    try {
      final uri = Uri.parse(url);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(result.toJson()),
      );

      if (response.statusCode == 200) {
        // Check for 'message' key regardless of success
        try {
          final body = jsonDecode(response.body);
          if (body is Map && body.containsKey('message')) {
            return ScanResponse(success: true, message: body['message']);
          }
        } catch (_) {
          // Response might not be JSON, ignore parsing error
        }
        return const ScanResponse(success: true);
      } else {
        // Try to parse error message
        String? errorMsg;
        try {
          final body = jsonDecode(response.body);
          if (body is Map && body.containsKey('message')) {
            errorMsg = body['message'];
          }
        } catch (_) {}
        return ScanResponse(
          success: false,
          message: errorMsg ?? 'Error: ${response.statusCode}',
        );
      }
    } catch (e) {
      return ScanResponse(success: false, message: 'Network Error');
    }
  }
}

class ScanResponse {
  final bool success;
  final String? message;

  const ScanResponse({required this.success, this.message});
}
