part of 'clock_screen.dart';

/* Step 2: selfie */

class ClockSelfieScreen extends StatefulWidget {
  const ClockSelfieScreen({
    required this.action,
    required this.schedule,
    required this.position,
    this.outsideNote,
    super.key,
  });

  final ClockAction action;
  final TodaySchedule schedule;
  final Position position;

  /// Set when continuing outside the office area; notes are then required.
  final String? outsideNote;

  @override
  State<ClockSelfieScreen> createState() => _ClockSelfieScreenState();
}

class _ClockSelfieScreenState extends State<ClockSelfieScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  String? _cameraError;
  late final _note = TextEditingController(text: widget.outsideNote);
  String? _phase;
  ApiFailure? _failure;
  bool _flashOn = false;

  bool get _noteRequired =>
      widget.outsideNote != null &&
      widget.schedule.outsideLocationAttendancePolicy == 'ALLOW_WITH_APPROVAL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (state == AppLifecycleState.inactive && camera != null) {
      _camera = null;
      camera.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _startCamera();
    }
  }

  Future<void> _startCamera() async {
    setState(() => _cameraError = null);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('NoCamera', null);
      final front = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _flashOn = false;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() => _cameraError = switch (error.code) {
            'CameraAccessDenied' ||
            'CameraAccessDeniedWithoutPrompt' ||
            'CameraAccessRestricted' =>
              'Camera access is blocked. Allow it in app settings to take a selfie.',
            'NoCamera' => 'No camera found on this device.',
            _ => 'The camera could not start. Try again.',
          });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cameraError = 'The camera could not start. Try again.');
    }
  }

  Future<void> _submit() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized || _phase != null) return;
    final note = _note.text.trim();
    if (_noteRequired && note.isEmpty) {
      setState(() => _failure = const ApiFailure(
            kind: ApiFailureKind.unknown,
            code: 'NOTE_REQUIRED',
            message:
                'Add a note explaining why you are outside the office area.',
          ));
      return;
    }
    final repository = context.read<AttendanceRepository>();
    final navigator = Navigator.of(context);
    setState(() {
      _failure = null;
      _phase = 'Taking photo…';
    });
    try {
      final photo = await camera.takePicture();
      if (mounted) setState(() => _phase = 'Uploading selfie…');
      final selfieUrl = await repository.uploadImage(photo.path);
      if (mounted) setState(() => _phase = 'Verifying face and submitting…');
      final position = widget.position;
      final record = await repository.clock(
        widget.action,
        ClockPosition(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          isMocked: position.isMocked,
        ),
        selfieUrl: selfieUrl,
        note: note,
      );
      navigator.pop(record);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = null;
        _failure = error is CameraException
            ? const ApiFailure(
                kind: ApiFailureKind.unknown,
                code: 'CAMERA',
                message: 'The photo could not be taken. Try again.',
              )
            : apiFailureOf(error);
      });
    }
  }

  Future<void> _toggleFlash() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    final next = !_flashOn;
    try {
      await camera.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } catch (_) {
      // Front cameras without a flash unit ignore flash mode changes.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = _phase != null;
    return Scaffold(
      appBar: _stepAppBar(widget.action, 2),
      body: Column(
        children: [
          _ScheduleBand(schedule: widget.schedule),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: _preview(context)),
                if (_camera != null) ...[
                  const Positioned.fill(
                    child: IgnorePointer(
                        child: CustomPaint(painter: _FaceGuidePainter())),
                  ),
                  Positioned(
                    top: 12,
                    left: 16,
                    right: 16,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          'Position your face inside the oval',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 14,
                    child: IconButton(
                      tooltip: _flashOn ? 'Turn off flash' : 'Turn on flash',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.55),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: busy ? null : _toggleFlash,
                      icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Material(
            color: theme.colorScheme.surfaceContainerLowest,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.action == ClockAction.clockOut)
                    EarlyClockOutNotice(
                      endsAt: widget.schedule.endsAt,
                      now: DateTime.now(),
                      timezone: widget.schedule.timezone,
                    ),
                  TextField(
                    key: const Key('clock.note'),
                    controller: _note,
                    enabled: !busy,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: _noteRequired ? 'Notes *' : 'Notes (optional)',
                      prefixIcon: const Icon(Icons.notes),
                      counterText: '',
                    ),
                  ),
                  if (_failure != null) ...[
                    const SizedBox(height: 10),
                    _FailureText(failure: _failure!),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('clock.submit'),
                    onPressed: _camera == null || busy ? null : _submit,
                    child: busy
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 12),
                              Text(_phase!),
                            ],
                          )
                        : const Text('Submit'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final camera = _camera;
    if (camera != null && camera.value.isInitialized) {
      final size = camera.value.previewSize;
      return ColoredBox(
        color: Colors.black,
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              // previewSize is landscape; the UI is portrait.
              width: size?.height ?? 720,
              height: size?.width ?? 1280,
              child: CameraPreview(camera),
            ),
          ),
        ),
      );
    }
    final error = _cameraError;
    return ColoredBox(
      color: const Color(0xFF2A2638),
      child: Center(
        child: error == null
            ? const CircularProgressIndicator(color: Colors.white)
            : Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.no_photography_outlined,
                        color: Colors.white, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                          onPressed: _startCamera,
                          child: const Text('Try again'),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white),
                          onPressed: Geolocator.openAppSettings,
                          child: const Text('App settings'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Dashed oval that frames the face.
class _FaceGuidePainter extends CustomPainter {
  const _FaceGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.62;
    final height = width * 1.32;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: width,
      height: height,
    );
    // Dim everything outside the oval.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addOval(rect),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final metric in (Path()..addOval(rect)).computeMetrics()) {
      for (double d = 0; d < metric.length; d += 22) {
        canvas.drawPath(metric.extractPath(d, d + 12), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FailureText extends StatelessWidget {
  const _FailureText({required this.failure});

  final ApiFailure failure;

  @override
  Widget build(BuildContext context) {
    final details = failure.details;
    final message = switch (failure.code) {
      'ATTENDANCE_OUTSIDE_GEOFENCE' =>
        'You are ${formatDistance((details['distanceFromOfficeMeters'] as num? ?? 0).toDouble())} from '
            '${details['office'] ?? 'the office'}. Go back, move within '
            '${details['allowedRadiusMeters']} m, and check again.',
      'FILE_INVALID' => 'The selfie could not be uploaded. Try again.',
      'NOTE_REQUIRED' || 'CAMERA' => failure.message,
      _ => failureMessage(failure),
    };
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: colors.onErrorContainer)),
    );
  }
}

/* Result */
