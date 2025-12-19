import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class CameraUtils {
  static InputImage? inputImageFromCameraImage(
    CameraImage image,
    CameraDescription camera,
    InputImageRotation rotation,
  ) {
    // In our case (Android landscape), rotation handling is critical.
    final format = InputImageFormatValue.fromRawValue(image.format.raw);

    // We only support NV21 (Android default) or YUV_420_888
    if (format == null ||
        (format != InputImageFormat.nv21 &&
            format != InputImageFormat.yuv420)) {
      return null;
    }

    // Since we are creating a plane data manually, we need to be careful.
    if (image.planes.length != 1 && format == InputImageFormat.nv21) {
      return null;
    }
    // NV21 has 1 plane in Flutter usually? No, often 3 but interleaved.
    // Actually, Flutter camera image for Android often gives 3 planes for YUV420.

    // Simplification: We will strictly follow the google_mlkit_commons example logic for Android.
    // However, since we are targeting Android only, we can simplify.

    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: Uint8List.fromList(
        image.planes.fold<List<int>>(
          <int>[],
          (previousValue, element) => previousValue..addAll(element.bytes),
        ),
      ),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation, // Derived from sensor orientation & UI orientation
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }
}
