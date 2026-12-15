part of 'clock_screen.dart';

/* Step 1: location */

enum _LocationProblem { serviceOff, denied, deniedForever, unavailable }

class ClockLocationScreen extends StatefulWidget {
  const ClockLocationScreen({
    required this.action,
    required this.schedule,
    this.livenessCamera = MlKitLivenessCamera.new,
    super.key,
  });

  final ClockAction action;
  final TodaySchedule schedule;
  final LivenessCamera Function() livenessCamera;

  @override
  State<ClockLocationScreen> createState() => _ClockLocationScreenState();
}

class _ClockLocationScreenState extends State<ClockLocationScreen> {
  final _mapKey = GlobalKey<AttendanceMapState>();
  Position? _position;
  _LocationProblem? _problem;
  bool _locating = false;
  bool _submitting = false;
  bool _advancing = false;
  bool _profilePhotoAdded = false;

  AttendanceOffice? get _office => widget.schedule.office;

  double? get _distance {
    final position = _position;
    final office = _office;
    if (position == null || office == null) return null;
    return distanceMeters(position.latitude, position.longitude,
        office.latitude, office.longitude);
  }

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _problem = null;
    });
    _LocationProblem? problem;
    Position? position;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        problem = _LocationProblem.serviceOff;
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.deniedForever) {
          problem = _LocationProblem.deniedForever;
        } else if (permission == LocationPermission.denied) {
          problem = _LocationProblem.denied;
        } else {
          // The outer timeout also covers a platform call that never returns
          // (seen when the OS location service hangs).
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
          ).timeout(const Duration(seconds: 25));
        }
      }
    } catch (_) {
      problem = _LocationProblem.unavailable;
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _position = position;
      _problem = problem;
    });
    if (position != null) _fitCamera();
  }

  void _fitCamera() => _mapKey.currentState?.fitCamera();

  Future<void> _next() async {
    if (_submitting || _advancing) return;
    _advancing = true;
    try {
      await _runNext();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _runNext() async {
    if (widget.schedule.faceVerificationRequired &&
        !widget.schedule.faceReferenceReady &&
        !_profilePhotoAdded) {
      final addPhoto = await showKnectDialog(
        context,
        icon: Icons.face_retouching_natural,
        tone: KnectDialogTone.warning,
        title: 'Add a profile photo first',
        message:
            'Your company verifies attendance with your face. Add a clear profile photo, then continue clocking in.',
        primaryLabel: 'Add profile photo',
        secondaryLabel: 'Not now',
      );
      if (addPhoto == true && mounted) {
        final saved = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const ProfilePhotoScreen()));
        if (mounted && saved == true) setState(() => _profilePhotoAdded = true);
      }
      return;
    }
    final distance = _distance;
    final office = _office;
    final needsSelfie = widget.schedule.faceVerificationRequired ||
        widget.schedule.livenessRequired;
    String? note;
    var confirmedOutside = false;
    if (distance != null && office != null && distance > office.radiusMeters) {
      final result = await showModalBottomSheet<_OutOfRangeResult>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => ClockOutsideLocationSheet(
          action: widget.action,
          distance: distance,
          office: office,
          policy: widget.schedule.outsideLocationAttendancePolicy,
          endsAt: widget.schedule.endsAt,
          timezone: widget.schedule.timezone,
        ),
      );
      if (!mounted || result == null) return;
      if (result.recheck) {
        unawaited(_locate());
        return;
      }
      note = result.note;
      confirmedOutside = true;
    }
    final navigator = Navigator.of(context);
    if (!needsSelfie && !confirmedOutside) {
      final confirmed = await showKnectBottomSheet<bool>(context,
          title: '${_verb(widget.action)} confirmation',
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.action == ClockAction.clockOut)
                  EarlyClockOutNotice(
                      endsAt: widget.schedule.endsAt,
                      now: DateTime.now(),
                      timezone: widget.schedule.timezone),
                _LocationSummary(
                    position: _position!, distance: distance, office: office),
                if (office != null)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                          '${office.name} · Office radius ${office.radiusMeters.round()} m')),
                const SizedBox(height: 16),
                Builder(
                    builder: (sheetContext) => FilledButton(
                        key: const Key('clock.confirm'),
                        onPressed: () => Navigator.pop(sheetContext, true),
                        child: const Text('Submit attendance'))),
              ]));
      if (!mounted || confirmed != true) return;
    }
    ClockSubmission? submission;
    if (widget.schedule.livenessRequired) {
      submission = await navigator.push<ClockSubmission>(
        MaterialPageRoute(
          builder: (_) => ClockLivenessScreen(
            action: widget.action,
            schedule: widget.schedule,
            position: _position!,
            outsideNote: note,
            camera: widget.livenessCamera,
          ),
        ),
      );
    } else if (needsSelfie) {
      submission = await navigator.push<ClockSubmission>(
        MaterialPageRoute(
          builder: (_) => ClockSelfieScreen(
            action: widget.action,
            schedule: widget.schedule,
            position: _position!,
            outsideNote: note,
          ),
        ),
      );
    } else {
      setState(() => _submitting = true);
      try {
        final position = _position!;
        submission = await context.read<AttendanceRepository>().clock(
            widget.action,
            ClockPosition(
                latitude: position.latitude,
                longitude: position.longitude,
                accuracy: position.accuracy,
                isMocked: position.isMocked),
            note: note);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(apiFailureOf(error).message)));
        }
        return;
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
    }
    if (submission?.pending == true && mounted) {
      unawaited(navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => ClockResultScreen.pending(
            action: widget.action,
            schedule: widget.schedule,
            submission: submission!,
            note: note,
            distanceMeters: _distance,
          ),
        ),
        result: true,
      ));
      return;
    }
    final record = submission?.record;
    if (record != null && mounted) {
      unawaited(navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              ClockResultScreen(action: widget.action, record: record),
        ),
        result: true,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _stepAppBar(widget.action, 1,
          totalSteps: widget.schedule.faceVerificationRequired ||
                  widget.schedule.livenessRequired
              ? 2
              : 1,
          actions: [
            IconButton(
              tooltip: 'Refresh location',
              onPressed: _locating ? null : _locate,
              icon: const Icon(Icons.refresh),
            ),
          ]),
      body: Column(
        children: [
          _ScheduleBand(schedule: widget.schedule),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: _buildMap(context)),
                if (_problem != null || _locating)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 16,
                    child: _LocationStatusCard(
                      locating: _locating,
                      problem: _problem,
                      onRetry: _locate,
                    ),
                  ),
                if (_position != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    // Clear of Google's required logo.
                    bottom: 40,
                    child: _LocationSummary(
                      position: _position!,
                      distance: _distance,
                      office: _office,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomAction(
        child: FilledButton(
          key: const Key('clock.next'),
          onPressed:
              _position == null || _locating || _submitting ? null : _next,
          child: const Text('Next'),
        ),
      ),
    );
  }

  Widget _buildMap(BuildContext context) {
    final office = _office;
    final position = _position;
    final user = context.read<AuthCubit>().state.user;
    final profile = context.read<ProfileCubit>().state.valueOrPrevious;
    final name = profile?.fullName ?? user?.email ?? '?';
    final initials = InitialsAvatar.initialsOf(name);

    return AttendanceMap(
      key: _mapKey,
      initials: initials,
      user: position == null
          ? null
          : MapPoint(position.latitude, position.longitude),
      office:
          office == null ? null : MapPoint(office.latitude, office.longitude),
      radiusMeters: office?.radiusMeters,
    );
  }
}

class _LocationStatusCard extends StatelessWidget {
  const _LocationStatusCard({
    required this.locating,
    required this.problem,
    required this.onRetry,
  });

  final bool locating;
  final _LocationProblem? problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (locating) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text('Finding your location…', style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }
    final (message, action, onPressed) = switch (problem!) {
      _LocationProblem.serviceOff => (
          'Location is turned off. Turn it on to record attendance.',
          'Open location settings',
          () => Geolocator.openLocationSettings(),
        ),
      _LocationProblem.denied => (
          'Knect needs your location to confirm you are at the office.',
          'Allow location',
          () async => onRetry(),
        ),
      _LocationProblem.deniedForever => (
          'Location access is blocked. Allow it in app settings.',
          'Open app settings',
          () => Geolocator.openAppSettings(),
        ),
      _LocationProblem.unavailable => (
          'Could not get a GPS fix. Move to an open area and retry.',
          'Retry',
          () async => onRetry(),
        ),
    };
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_off_outlined,
                    color: theme.colorScheme.error),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(message, style: theme.textTheme.bodyMedium)),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onPressed, child: Text(action)),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSummary extends StatelessWidget {
  const _LocationSummary(
      {required this.position, required this.distance, required this.office});

  final Position position;
  final double? distance;
  final AttendanceOffice? office;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inside =
        distance != null && office != null && distance! <= office!.radiusMeters;
    final warnings = [
      if (position.accuracy > 100)
        'Weak GPS signal (±${position.accuracy.round()} m)',
      if (position.isMocked) 'Mock location detected; this will be flagged',
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  distance == null
                      ? Icons.my_location
                      : inside
                          ? Icons.check_circle
                          : Icons.error_outline,
                  size: 20,
                  color: distance == null
                      ? theme.colorScheme.primary
                      : inside
                          ? const Color(0xFF1F8A5B)
                          : theme.colorScheme.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    distance == null
                        ? 'Location found · ±${position.accuracy.round()} m'
                        : inside
                            ? 'You are in the office area'
                            : '${formatDistance(distance!)} from ${office!.name}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            for (final warning in warnings)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 30),
                child: Text(
                  warning,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.tertiary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/* Out of range */

class _OutOfRangeResult {
  const _OutOfRangeResult.recheck()
      : recheck = true,
        note = null;
  const _OutOfRangeResult.proceed(this.note) : recheck = false;

  final bool recheck;
  final String? note;
}

class ClockOutsideLocationSheet extends StatefulWidget {
  const ClockOutsideLocationSheet({
    required this.action,
    required this.distance,
    required this.office,
    required this.policy,
    this.endsAt,
    this.timezone,
    super.key,
  });

  final ClockAction action;
  final double distance;
  final AttendanceOffice office;
  final String policy;
  final DateTime? endsAt;
  final String? timezone;

  @override
  State<ClockOutsideLocationSheet> createState() => _OutOfRangeSheetState();
}

class _OutOfRangeSheetState extends State<ClockOutsideLocationSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canContinue = widget.policy != 'BLOCK';
    final noteRequired = widget.policy == 'ALLOW_WITH_APPROVAL';
    final where =
        '${formatDistance(widget.distance)} from ${widget.office.name}';
    final radius = formatDistance(widget.office.radiusMeters);
    final colors = theme.colorScheme;
    final verb = widget.action == ClockAction.clockIn ? 'clock in' : 'clock out';
    final message = noteRequired
        ? 'Your location is outside ${widget.office.name}. You can still $verb with mandatory notes for manager approval.'
        : canContinue
            ? 'You can continue. Your attendance will be marked as outside the office area.'
            : 'Move closer to ${widget.office.name} and check your location again.';
    return SafeArea(
      top: false,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .92,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Outside office range',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(width: 10),
                    KnectRoundButton(
                      key: const Key('clock.outsideClose'),
                      tooltip: 'Close',
                      onTap: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(19, 4, 19, 26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _RangeFactCard(
                              icon: KnectDuoIconName.mapPinOff,
                              tint: KnectTint.rose,
                              label: 'Your distance',
                              value: formatDistance(widget.distance),
                              subtitle: 'From office',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _RangeFactCard(
                              icon: KnectDuoIconName.mapPin,
                              tint: KnectTint.blue,
                              label: 'Allowed radius',
                              value: radius,
                              subtitle: 'Office range',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        where,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (widget.action == ClockAction.clockOut &&
                          widget.endsAt != null &&
                          widget.timezone != null) ...[
                        const SizedBox(height: 16),
                        EarlyClockOutNotice(
                          endsAt: widget.endsAt,
                          now: DateTime.now(),
                          timezone: widget.timezone!,
                        ),
                      ],
                      if (noteRequired) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Notes · required',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 7),
                        TextField(
                          key: const Key('clock.outsideNote'),
                          controller: _note,
                          maxLength: 500,
                          minLines: 2,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'e.g. Meeting at the client office',
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (canContinue)
                        FilledButton(
                          onPressed: noteRequired && _note.text.trim().isEmpty
                              ? null
                              : () => Navigator.pop(
                                  context,
                                  _OutOfRangeResult.proceed(
                                      _note.text.trim())),
                          child: Text(widget.action == ClockAction.clockIn
                              ? 'Continue Clock In'
                              : 'Continue Clock Out'),
                        )
                      else
                        FilledButton(
                          onPressed: () => Navigator.pop(
                              context, const _OutOfRangeResult.recheck()),
                          child: const Text('Recheck location'),
                        ),
                      if (canContinue) ...[
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => Navigator.pop(
                              context, const _OutOfRangeResult.recheck()),
                          child: const Text('Recheck location'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeFactCard extends StatelessWidget {
  const _RangeFactCard({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final KnectDuoIconName icon;
  final KnectTint tint;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final fg = light
        ? tint.foreground
        : Color.lerp(tint.foreground, Colors.white, 0.45)!;
    return KnectCard(
      tint: tint,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KnectDuoIcon(icon, size: 30),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.65,
              color: fg,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: KnectTypography.fontFamily,
              fontSize: 12,
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
