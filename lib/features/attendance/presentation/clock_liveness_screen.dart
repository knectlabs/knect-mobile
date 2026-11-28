part of 'clock_screen.dart';

/* Step 2 (when the organization requires it): liveness check, then selfie */

/// Asks for the server-issued gestures one by one, then takes the selfie and
/// submits the clock action with the liveness report.
class ClockLivenessScreen extends StatefulWidget {
  const ClockLivenessScreen({
    required this.action,
    required this.schedule,
    required this.position,
    this.outsideNote,
    this.camera = MlKitLivenessCamera.new,
    this.reportNow,
    super.key,
  });

  final ClockAction action;
  final TodaySchedule schedule;
  final Position position;
  final String? outsideNote;
  final LivenessCamera Function() camera;
  final DateTime Function()? reportNow;

  /// Time kept back from the challenge lifetime for upload and submit.
  static const submitMargin = Duration(seconds: 10);

  @override
  State<ClockLivenessScreen> createState() => _ClockLivenessScreenState();
}

class _ClockLivenessScreenState extends State<ClockLivenessScreen>
    with WidgetsBindingObserver {
  LivenessCamera? _camera;
  bool _cameraReady = false;
  String? _cameraError;
  LivenessChallenge? _challenge;
  LivenessSequence? _sequence;
  ApiFailure? _failure;
  Timer? _timer;
  int _secondsLeft = 0;
  bool _timedOut = false;
  String? _phase;
  int _attempt = 0;
  bool _streamStopped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
    _newChallenge();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final camera = _camera;
    if (state == AppLifecycleState.inactive && camera != null) {
      _camera = null;
      _cameraReady = false;
      _timer?.cancel();
      _challenge = null;
      _sequence = null;
      camera.dispose();
      if (mounted) setState(() {});
    } else if (state == AppLifecycleState.resumed &&
        _camera == null &&
        _phase == null) {
      _retry();
    }
  }

  Future<void> _startCamera() async {
    final camera = widget.camera();
    _camera = camera;
    setState(() {
      _cameraReady = false;
      _cameraError = null;
    });
    try {
      await camera.start(_onFace, onError: (message) {
        if (!mounted || _camera != camera || _phase != null) return;
        _timer?.cancel();
        setState(() {
          _cameraReady = false;
          _cameraError = message;
        });
      });
      if (!mounted || _camera != camera) return;
      setState(() => _cameraReady = _cameraError == null);
    } on CameraException catch (error) {
      await camera.dispose();
      if (_camera == camera) _camera = null;
      if (!mounted) return;
      setState(() => _cameraError = switch (error.code) {
            'CameraAccessDenied' ||
            'CameraAccessDeniedWithoutPrompt' ||
            'CameraAccessRestricted' =>
              'Camera access is blocked. Allow it in app settings to continue.',
            'NoCamera' => 'No camera found on this device.',
            _ => 'The camera could not start. Try again.',
          });
    } catch (_) {
      await camera.dispose();
      if (!mounted || _camera != camera) return;
      _camera = null;
      setState(() => _cameraError = 'The camera could not start. Try again.');
    }
  }

  Future<void> _newChallenge() async {
    final attempt = ++_attempt;
    _timer?.cancel();
    setState(() {
      _challenge = null;
      _sequence = null;
      _failure = null;
      _timedOut = false;
    });
    try {
      final challenge =
          await context.read<AttendanceRepository>().livenessChallenge();
      if (!mounted || attempt != _attempt) return;
      // Report timestamps on the server's timeline (issue time + elapsed) so
      // a skewed device clock does not fail the check.
      final elapsed = Stopwatch()..start();
      final limit = challenge.ttl > ClockLivenessScreen.submitMargin * 2
          ? challenge.ttl - ClockLivenessScreen.submitMargin
          : challenge.ttl;
      setState(() {
        _challenge = challenge;
        _sequence = LivenessSequence(
          challenge.actions,
          now:
              widget.reportNow ?? () => challenge.issuedAt.add(elapsed.elapsed),
        );
        _secondsLeft = limit.inSeconds;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          _secondsLeft--;
          if (_secondsLeft <= 0) {
            timer.cancel();
            _timedOut = true;
          }
        });
      });
    } catch (error) {
      if (!mounted || attempt != _attempt) return;
      setState(() => _failure = apiFailureOf(error));
    }
  }

  void _onFace(FaceSample? face) {
    final sequence = _sequence;
    if (!mounted ||
        !_cameraReady ||
        sequence == null ||
        _timedOut ||
        _phase != null) {
      return;
    }
    if (!sequence.add(face)) return;
    setState(() {});
    if (sequence.done) _submit();
  }

  Future<void> _submit() async {
    final camera = _camera;
    final challenge = _challenge;
    final sequence = _sequence;
    if (camera == null || challenge == null || sequence == null) return;
    _timer?.cancel();
    final repository = context.read<AttendanceRepository>();
    final navigator = Navigator.of(context);
    _streamStopped = true;
    setState(() => _phase = 'Taking photo…');
    try {
      final path = await camera.takePicture();
      if (!mounted) return;
      setState(() => _phase = 'Uploading selfie…');
      final selfieUrl = await repository.uploadImage(path);
      if (!mounted) return;
      setState(() => _phase = 'Submitting…');
      final position = widget.position;
      final submission = await repository.clock(
        widget.action,
        ClockPosition(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy,
          isMocked: position.isMocked,
        ),
        selfieUrl: selfieUrl,
        note: widget.outsideNote,
        liveness: LivenessProof(challenge.id, sequence.completed),
      );
      if (mounted) navigator.pop(submission);
    } catch (error) {
      if (!mounted) return;
      // The challenge is single-use; a retry needs a fresh one and a
      // restarted stream.
      setState(() {
        _phase = null;
        _timedOut = true;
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

  Future<void> _retry() async {
    // The photo attempt stops the face stream, so restart the camera then too.
    if (_camera == null || !_cameraReady || _streamStopped) {
      _streamStopped = false;
      final old = _camera;
      _camera = null;
      await old?.dispose();
      if (!mounted) return;
      await _startCamera();
      if (!mounted) return;
    }
    await _newChallenge();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sequence = _sequence;
    final current = sequence?.current;
    final busy = _phase != null;
    final canRetry = !busy && (_timedOut || _failure != null);
    return Scaffold(
      appBar: _stepAppBar(widget.action, 2),
      body: Column(
        children: [
          _ScheduleBand(schedule: widget.schedule),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: _preview()),
                if (_cameraReady)
                  const Positioned.fill(
                    child: IgnorePointer(
                        child: CustomPaint(painter: _FaceGuidePainter())),
                  ),
                if (_challenge != null && !_timedOut && !busy)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      key: const Key('liveness.timer'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${_secondsLeft ~/ 60}:'
                        '${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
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
                  if (sequence != null) ...[
                    Text(
                      'Face check · ${(sequence.index + 1).clamp(1, sequence.length)} of ${sequence.length}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: sequence.index / sequence.length,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_failure == null)
                    Text(
                      key: const Key('liveness.instruction'),
                      busy
                          ? _phase!
                          : _timedOut && _failure == null
                              ? 'Time is up. Try again to get new instructions.'
                              : current?.instruction ?? 'Preparing face check…',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  if (_failure != null) ...[
                    const SizedBox(height: 10),
                    _FailureText(failure: _failure!),
                  ],
                  const SizedBox(height: 12),
                  if (busy)
                    const Center(child: CircularProgressIndicator())
                  else if (canRetry)
                    FilledButton(
                      key: const Key('liveness.retry'),
                      onPressed: _retry,
                      child: const Text('Try again'),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _preview() {
    final camera = _camera;
    if (camera != null && _cameraReady) {
      return ColoredBox(
        color: Colors.black,
        child: ClipRect(child: Center(child: camera.preview())),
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
                      key: const Key('liveness.cameraError'),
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
                          onPressed: _retry,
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
