import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../core/theme/app_theme.dart';

/// What the liveness check hands back: a still selfie plus the challenges
/// the person actually performed in front of the camera.
class LivenessResult {
  LivenessResult({required this.selfiePath, required this.challenges});

  final String selfiePath;
  final List<String> challenges;
}

enum _Step { blink, turn, smile, lookStraight }

/// Active liveness check, run on the phone with ML Kit face detection.
/// The person has to blink, turn their head and smile in a random order,
/// then look straight at the camera for the selfie. A printed photo or a
/// still image cannot do that. An admin still compares the selfie to the ID.
class LivenessCaptureScreen extends StatefulWidget {
  const LivenessCaptureScreen({super.key});

  @override
  State<LivenessCaptureScreen> createState() => _LivenessCaptureScreenState();
}

class _LivenessCaptureScreenState extends State<LivenessCaptureScreen> {
  CameraController? _controller;
  late final FaceDetector _detector;

  late final List<_Step> _steps;
  int _index = 0;
  final List<String> _performed = [];

  bool _busy = false;
  bool _done = false;
  bool _capturing = false;
  String? _error;
  bool _faceVisible = false;

  // Blink state machine: open -> closed -> open.
  bool _sawEyesOpen = false;
  bool _sawEyesClosed = false;
  int _stableFrames = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.3,
      ),
    );
    final order = [_Step.blink, _Step.turn, _Step.smile]..shuffle(Random());
    _steps = [...order, _Step.lookStraight];
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      if (!mounted) return;
      setState(() => _controller = controller);
      await controller.startImageStream(_onFrame);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not open the camera. Allow camera access for Packer in Settings and try again.',
        );
      }
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    final controller = _controller;
    if (controller != null && controller.value.isStreamingImages) {
      controller.stopImageStream().catchError((_) {});
    }
    controller?.dispose();
    _detector.close();
    super.dispose();
  }

  InputImage? _toInputImage(CameraImage image) {
    final controller = _controller;
    if (controller == null) return null;
    final rotation = InputImageRotationValue.fromRawValue(
      controller.description.sensorOrientation,
    );
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (rotation == null || format == null || image.planes.length != 1) {
      return null;
    }
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_busy || _done || _capturing) return;
    _busy = true;
    try {
      final input = _toInputImage(image);
      if (input == null) return;
      final faces = await _detector.processImage(input);
      if (!mounted) return;

      final visible = faces.length == 1;
      if (visible != _faceVisible) setState(() => _faceVisible = visible);
      if (!visible) {
        _stableFrames = 0;
        return;
      }
      _evaluate(faces.first);
    } catch (_) {
      // Skip a bad frame.
    } finally {
      _busy = false;
    }
  }

  void _evaluate(Face face) {
    final step = _steps[_index];
    final yaw = face.headEulerAngleY ?? 0;
    final left = face.leftEyeOpenProbability ?? 1;
    final right = face.rightEyeOpenProbability ?? 1;
    final smile = face.smilingProbability ?? 0;
    final eyesOpen = left > 0.6 && right > 0.6;
    final eyesClosed = left < 0.25 && right < 0.25;

    switch (step) {
      case _Step.blink:
        if (eyesOpen) {
          _sawEyesOpen = true;
          if (_sawEyesClosed) _complete('blink');
        } else if (eyesClosed && _sawEyesOpen) {
          _sawEyesClosed = true;
        }
      case _Step.turn:
        if (yaw.abs() > 22) {
          _complete(yaw > 0 ? 'turn_left' : 'turn_right');
        }
      case _Step.smile:
        if (smile > 0.8) _complete('smile');
      case _Step.lookStraight:
        // Hold still, facing the camera, eyes open, for a few frames.
        if (yaw.abs() < 8 && eyesOpen && smile < 0.6) {
          _stableFrames++;
          if (_stableFrames >= 5) _capture();
        } else {
          _stableFrames = 0;
        }
    }
  }

  void _complete(String challenge) {
    HapticFeedback.lightImpact();
    _performed.add(challenge);
    _sawEyesOpen = false;
    _sawEyesClosed = false;
    _stableFrames = 0;
    setState(() => _index++);
  }

  Future<void> _capture() async {
    if (_capturing) return;
    _capturing = true;
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.stopImageStream();
      final file = await controller.takePicture();
      if (!mounted) return;
      setState(() => _done = true);
      HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.of(
        context,
      ).pop(LivenessResult(selfiePath: file.path, challenges: _performed));
    } catch (_) {
      _capturing = false;
      if (mounted) {
        setState(() => _error = 'Could not take the selfie. Please try again.');
      }
    }
  }

  String get _instruction {
    if (_done) return 'Done';
    if (!_faceVisible) return 'Put your face inside the circle';
    return switch (_steps[_index]) {
      _Step.blink => 'Blink your eyes',
      _Step.turn => 'Turn your head to either side',
      _Step.smile => 'Smile',
      _Step.lookStraight => 'Look straight at the camera and hold still',
    };
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final progress = _done ? 1.0 : _index / _steps.length;

    return Scaffold(
      backgroundColor: AppColors.ink,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.onInk,
        elevation: 0,
        title: const Text('Live selfie'),
      ),
      body: SafeArea(
        child: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.onInk),
                  ),
                ),
              )
            : Column(
                children: [
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final size = min(box.maxWidth - 48, box.maxHeight);
                          return SizedBox(
                            width: size,
                            height: size,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipOval(
                                  child:
                                      controller == null ||
                                          !controller.value.isInitialized
                                      ? const ColoredBox(
                                          color: AppColors.inkSoft,
                                        )
                                      : FittedBox(
                                          fit: BoxFit.cover,
                                          child: SizedBox(
                                            width: controller
                                                .value
                                                .previewSize!
                                                .height,
                                            height: controller
                                                .value
                                                .previewSize!
                                                .width,
                                            child: CameraPreview(controller),
                                          ),
                                        ),
                                ),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(end: progress),
                                  duration: const Duration(milliseconds: 350),
                                  builder: (context, value, _) =>
                                      CircularProgressIndicator(
                                        value: value == 0 ? 0.001 : value,
                                        strokeWidth: 6,
                                        backgroundColor: AppColors.inkSoft,
                                        color: _faceVisible || _done
                                            ? AppColors.primary
                                            : AppColors.warning,
                                      ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        _instruction,
                        key: ValueKey(_instruction),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.onInk,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _steps.length; i++)
                          Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _index || _done
                                  ? AppColors.primary
                                  : AppColors.inkSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
