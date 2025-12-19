import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:provider/provider.dart';
import '../../core/utils/camera_utils.dart';
import '../../domain/entities/mrz_result.dart';
import '../providers/app_provider.dart';
import '../providers/scan_provider.dart';
import '../widgets/camera_overlay.dart';
import '../widgets/result_dialog.dart';
import 'settings_screen.dart';
import '../../main.dart'; // for cameras list

enum ProcessMode { local, post }

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  DateTime _lastProcessTime = DateTime.fromMillisecondsSinceEpoch(0);
  static const int _throttleMs = 2000; // Continuous scan throttle

  // Flash state
  bool _flashOn = false;

  // Process mode
  ProcessMode _processMode = ProcessMode.local;

  // Feedback state
  bool _showSuccess = false;
  bool _showError = false;
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    lockOrientation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    unlockOrientation();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-initialize camera on resume logic is good practice
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> openUi(Future<void> Function() callback) async {
    await unlockOrientation();
    await callback();
    await lockOrientation();
  }

  Future<void> lockOrientation() {
    // Landscape lock
    return SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> unlockOrientation() {
    return SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  Future<void> _initCamera() async {
    if (cameras.isEmpty) return;

    // Pick first camera, usually back
    final camera = cameras.first;
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21, // Android friendly
    );

    try {
      await _controller!.initialize();
      // Lock exposure or focus if possible? auto is default.

      setState(() {
        _isCameraInitialized = true;
      });

      _checkContinuousMode();
    } catch (e) {
      // Handle camera error
    }
  }

  void _checkContinuousMode() {
    final continuous = context.read<AppProvider>().continuousMode;
    if (continuous &&
        _controller != null &&
        _controller!.value.isInitialized &&
        !_controller!.value.isStreamingImages) {
      _startImageStream();
    } else if (!continuous &&
        _controller != null &&
        _controller!.value.isStreamingImages) {
      _controller!.stopImageStream();
    }
  }

  void _startImageStream() {
    _controller?.startImageStream((image) async {
      if (DateTime.now().difference(_lastProcessTime).inMilliseconds <
          _throttleMs) {
        return;
      }
      _lastProcessTime = DateTime.now();

      // Process
      final scanProvider = context.read<ScanProvider>();
      if (scanProvider.isProcessing || _showSuccess || _showError) return;

      final rotation = InputImageRotation
          .rotation90deg; // Landscape Left implies frames might need rotation calc.
      // Actually, on Android, back camera sensor is usually 90.
      // We can use helper from mlkit sample, but sticking to hardcoded for "Android Landscape" if locked.
      // Ideally we use:
      // InputImageRotationValue.fromRawValue(camera.sensorOrientation)

      final inputImage = CameraUtils.inputImageFromCameraImage(
        image,
        cameras.first,
        rotation, // Use the variable
      );

      if (inputImage != null) {
        final result = await scanProvider.processImage(inputImage);
        if (result != null) {
          _handleResult(result);
        }
      }
    });
  }

  Future<void> _captureManual() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    final scanProvider = context.read<ScanProvider>();
    if (scanProvider.isProcessing) return;

    try {
      final file = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(file.path);
      final result = await scanProvider.processImage(inputImage);

      if (result != null) {
        _handleResult(result);
      } else {
        _showFeedback(false, "No MRZ Found");
      }
    } catch (e) {
      _showFeedback(false, "Error");
    }
  }

  void _handleResult(MRZResult result) async {
    final appProvider = context.read<AppProvider>();
    final scanProvider = context.read<ScanProvider>();
    final isPostMode =
        _processMode == ProcessMode.post &&
        appProvider.serverUrl != null &&
        appProvider.serverUrl!.isNotEmpty;

    if (isPostMode) {
      // POST Mode
      await scanProvider.submitResult(appProvider.serverUrl!);
      if (scanProvider.uploadSuccess) {
        _showFeedback(true, scanProvider.uploadStatusMessage);
      } else {
        _showFeedback(false, scanProvider.uploadStatusMessage);
      }
    } else {
      if (mounted) {
        await showDialog(
          context: context,
          builder: (_) => ResultDialog(
            result: result,
            isPostMode: _processMode == ProcessMode.post,
          ),
        );
      }

      // Resume if continuous
      _checkContinuousMode();
    }
  }

  void _showFeedback(bool success, String? message) {
    setState(() {
      _showSuccess = success;
      _showError = !success;
      _feedbackMessage = message;
    });

    // Auto hide after 2s
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showSuccess = false;
          _showError = false;
          _feedbackMessage = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final continuous = appProvider.continuousMode;

    // React to mode change
    // Using a post-frame callback or Effect equivalent might be safer but build is okay if idempotent
    if (_isCameraInitialized) {
      // We can't really call start/stop stream inside build.
      // Ideally we use a listener.
      // We'll rely on the settings screen pop or AppProvider notify to re-trigger?
      // Let's add a listener in initState/didChangeDependencies?
      // For now, let's assume manual toggle in settings triggers rebuild.
      // We need to sync controller state.
      if (continuous &&
          _controller != null &&
          !_controller!.value.isStreamingImages) {
        // _startImageStream(); // UNSAFE in build
        // Defer
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _checkContinuousMode(),
        );
      } else if (!continuous &&
          _controller != null &&
          _controller!.value.isStreamingImages) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _checkContinuousMode(),
        );
      }
    }

    if (!_isCameraInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Row(
        children: [
          // Camera Area
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(_controller!),
                const CameraOverlay(),
                // Feedback Overlay
                if (_showSuccess || _showError)
                  Container(
                    color: Colors.black54,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _showSuccess ? Icons.check_circle : Icons.error,
                            color: _showSuccess ? Colors.green : Colors.red,
                            size: 80,
                          ),
                          if (_feedbackMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 16.0),
                              child: Text(
                                _feedbackMessage!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Controls Area
          Container(
            width: 120,
            color: Colors.black,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Flash?
                IconButton(
                  icon: Icon(
                    Icons.flash_on,
                    color: _flashOn ? Colors.white : Colors.grey,
                  ),
                  onPressed: () {
                    _controller!.setFlashMode(
                      _flashOn == false ? FlashMode.torch : FlashMode.off,
                    );
                    setState(() => _flashOn = !_flashOn);
                  },
                ),
                // Mode Indicator
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (_processMode == ProcessMode.local) {
                        _processMode = ProcessMode.post;
                      } else {
                        _processMode = ProcessMode.local;
                      }
                    });
                  },
                  icon: Icon(
                    _processMode == ProcessMode.post &&
                            appProvider.serverUrl != null &&
                            appProvider.serverUrl!.isNotEmpty
                        ? Icons.http
                        : Icons.phone_android,
                    color: Colors.white,
                  ),
                ),
                // Capture Button (only if not continuous)
                if (!continuous)
                  FloatingActionButton(
                    backgroundColor: Colors.white,
                    onPressed: _captureManual,
                    child: const Icon(Icons.camera_alt, color: Colors.black),
                  ),
                Icon(
                  Icons.adf_scanner,
                  color: continuous ? Colors.green : Colors.grey,
                  size: 40,
                ),

                // Settings
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white),
                  onPressed: () {
                    // Stop stream before nav?
                    if (_controller!.value.isStreamingImages) {
                      _controller!.stopImageStream();
                    }

                    openUi(() async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                      _checkContinuousMode();
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
