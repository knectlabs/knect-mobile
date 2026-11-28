import 'dart:io';
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../domain/liveness.dart';
import 'camera_frame.dart';

/// Front camera that reports face samples while streaming and can then take
/// the selfie. Errors from [start] are [CameraException]s.
abstract class LivenessCamera {
  Future<void> start(void Function(FaceSample? face) onFace,
      {void Function(String message)? onError});

  /// Camera preview; only valid after [start] completed.
  Widget preview();

  /// Stops the face stream and takes a photo; returns the file path.
  Future<String> takePicture();

  Future<void> dispose();
}

/// [LivenessCamera] backed by the camera plugin and ML Kit face detection
/// (classification + head Euler angles).
class MlKitLivenessCamera implements LivenessCamera {
  CameraController? _controller;
  CameraDescription? _description;
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );
  bool _processing = false;
  bool _disposed = false;
  Completer<void>? _frameDone;
  int _failedFrames = 0;
  Future<void>? _closing;

  @override
  Future<void> start(void Function(FaceSample? face) onFace,
      {void Function(String message)? onError}) async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw CameraException('NoCamera', null);
    final front = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
      // Single-plane formats ML Kit accepts from bytes.
      imageFormatGroup:
          Platform.isIOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.nv21,
    );
    _controller = controller;
    _description = front;
    await controller.initialize();
    if (_disposed) return;
    await controller.startImageStream((image) async {
      if (_processing || _disposed) return;
      _processing = true;
      _frameDone = Completer<void>();
      try {
        final input = _inputImage(image);
        if (input == null) {
          throw const FormatException('Unsupported camera frame');
        }
        final faces = await _detector.processImage(input);
        if (_disposed) return;
        _failedFrames = 0;
        onFace(faces.length == 1 ? _sample(faces.single) : null);
      } catch (_) {
        if (!_disposed && ++_failedFrames == 10) {
          onError?.call('Could not read the camera. Try again.');
        }
      } finally {
        _processing = false;
        _frameDone?.complete();
      }
    });
  }

  @override
  Widget preview() => CameraPreview(_controller!);

  @override
  Future<String> takePicture() async {
    final controller = _controller!;
    if (controller.value.isStreamingImages) {
      await controller.stopImageStream();
    }
    await _frameDone?.future;
    final photo = await controller.takePicture();
    return photo.path;
  }

  @override
  Future<void> dispose() => _closing ??= _close();

  Future<void> _close() async {
    _disposed = true;
    final controller = _controller;
    _controller = null;
    try {
      if (controller != null && controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } on CameraException {
      // Already stopped.
    }
    await _frameDone?.future;
    await controller?.dispose();
    await _detector.close();
  }

  InputImage? _inputImage(CameraImage image) {
    final description = _description!;
    const orientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270
    };
    final deviceRotation = orientations[_controller!.value.deviceOrientation]!;
    final degrees = Platform.isIOS
        ? description.sensorOrientation
        : description.lensDirection == CameraLensDirection.front
            ? (description.sensorOrientation + deviceRotation) % 360
            : (description.sensorOrientation - deviceRotation + 360) % 360;
    final rotation = InputImageRotationValue.fromRawValue(degrees);
    if (rotation == null) return null;
    final planes = image.planes;
    final rawFormat =
        InputImageFormatValue.fromRawValue(image.format.raw as int);
    final isYuv = Platform.isAndroid && planes.length == 3;
    if (!isYuv &&
        (planes.length != 1 ||
            (Platform.isIOS
                ? rawFormat != InputImageFormat.bgra8888
                : rawFormat != InputImageFormat.nv21))) {
      return null;
    }
    final bytes = isYuv
        ? yuv420ToNv21(
            width: image.width,
            height: image.height,
            y: planes[0].bytes,
            u: planes[1].bytes,
            v: planes[2].bytes,
            yRowStride: planes[0].bytesPerRow,
            uRowStride: planes[1].bytesPerRow,
            vRowStride: planes[2].bytesPerRow,
            uPixelStride: planes[1].bytesPerPixel ?? 1,
            vPixelStride: planes[2].bytesPerPixel ?? 1)
        : planes.first.bytes;
    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: isYuv ? InputImageFormat.nv21 : rawFormat!,
        bytesPerRow: isYuv ? image.width : planes.first.bytesPerRow,
      ),
    );
  }

  static FaceSample _sample(Face face) {
    return FaceSample(
      leftEyeOpen: face.leftEyeOpenProbability,
      rightEyeOpen: face.rightEyeOpenProbability,
      smiling: face.smilingProbability,
      headEulerY: face.headEulerAngleY,
    );
  }
}
