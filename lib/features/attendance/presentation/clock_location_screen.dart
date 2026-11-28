part of 'clock_screen.dart';

/* Step 1: location */

enum _LocationProblem { serviceOff, denied, deniedForever, unavailable }

class ClockLocationScreen extends StatefulWidget {
  const ClockLocationScreen(
      {required this.action, required this.schedule, super.key});

  final ClockAction action;
  final TodaySchedule schedule;

  @override
  State<ClockLocationScreen> createState() => _ClockLocationScreenState();
}

class _ClockLocationScreenState extends State<ClockLocationScreen> {
  final _map = MapController();
  Position? _position;
  _LocationProblem? _problem;
  bool _locating = false;
  bool _submitting = false;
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

  void _fitCamera() {
    final points = [
      if (_position != null) LatLng(_position!.latitude, _position!.longitude),
      if (_office != null) LatLng(_office!.latitude, _office!.longitude),
    ];
    if (points.isEmpty) return;
    try {
      if (points.length == 1 || (_distance ?? 0) < 150) {
        _map.move(points.first, 17);
      } else {
        _map.fitCamera(CameraFit.coordinates(
          coordinates: points,
          padding: const EdgeInsets.all(72),
          maxZoom: 17,
        ));
      }
    } catch (_) {
      // Map not laid out yet; its initial camera already covers the points.
    }
  }

  Future<void> _next() async {
    if (_submitting) return;
    if (widget.schedule.faceVerificationRequired &&
        !widget.schedule.faceReferenceReady &&
        !_profilePhotoAdded) {
      final addPhoto = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: const Text('Profile photo required'),
                  content: const Text(
                      'Profile photo required. Your company requires face verification for attendance.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Not now')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Add profile photo')),
                  ]));
      if (addPhoto == true && mounted) {
        final saved = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const ProfilePhotoScreen()));
        if (mounted && saved == true) setState(() => _profilePhotoAdded = true);
      }
      return;
    }
    final distance = _distance;
    final office = _office;
    String? note;
    if (distance != null && office != null && distance > office.radiusMeters) {
      final result = await showModalBottomSheet<_OutOfRangeResult>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => ClockOutsideLocationSheet(
          action: widget.action,
          distance: distance,
          office: office,
          policy: widget.schedule.outsideLocationAttendancePolicy,
        ),
      );
      if (!mounted || result == null) return;
      if (result.recheck) {
        unawaited(_locate());
        return;
      }
      note = result.note;
    }
    final navigator = Navigator.of(context);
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
              if (note != null)
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('Notes: $note')),
              const SizedBox(height: 16),
              Builder(
                  builder: (sheetContext) => FilledButton(
                      key: const Key('clock.confirm'),
                      onPressed: () => Navigator.pop(sheetContext, true),
                      child: Text(widget.schedule.livenessRequired
                          ? 'Continue to liveness check'
                          : widget.schedule.faceVerificationRequired
                              ? 'Continue to selfie'
                              : 'Submit attendance'))),
            ]));
    if (!mounted || confirmed != true) return;
    ClockSubmission? submission;
    if (widget.schedule.livenessRequired) {
      submission = await navigator.push<ClockSubmission>(
        MaterialPageRoute(
          builder: (_) => ClockLivenessScreen(
            action: widget.action,
            schedule: widget.schedule,
            position: _position!,
            outsideNote: note,
          ),
        ),
      );
    } else if (!widget.schedule.faceVerificationRequired) {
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
    } else {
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
    }
    if (submission?.pending == true && mounted) {
      await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
                  title: const Text('Attendance pending approval'),
                  content: const Text(
                      'Your attendance request has been submitted to your manager. It will be recorded after approval.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'))
                  ]));
      if (mounted) navigator.pop(true);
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
                    // Clear of the map attribution line.
                    bottom: 64,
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
    final colors = Theme.of(context).colorScheme;
    final office = _office;
    final position = _position;
    final officePoint =
        office == null ? null : LatLng(office.latitude, office.longitude);
    final userPoint =
        position == null ? null : LatLng(position.latitude, position.longitude);
    final center = userPoint ?? officePoint;
    if (center == null) {
      return ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Center(
          child: Icon(Icons.map_outlined,
              size: 48, color: colors.onSurfaceVariant),
        ),
      );
    }
    final user = context.read<AuthCubit>().state.user;
    final profile = context.read<ProfileCubit>().state.valueOrPrevious;
    final name = profile?.fullName ?? user?.email ?? '?';
    final initials = name
        .split(RegExp(r'[\s@.]'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 17,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.knect.mobile',
        ),
        if (officePoint != null)
          CircleLayer(circles: [
            CircleMarker(
              point: officePoint,
              radius: office!.radiusMeters,
              useRadiusInMeter: true,
              color: BrandColors.primaryViolet.withValues(alpha: 0.14),
              borderColor: BrandColors.primaryViolet,
              borderStrokeWidth: 1.5,
            ),
          ]),
        MarkerLayer(markers: [
          if (officePoint != null)
            Marker(
              point: officePoint,
              width: 36,
              height: 36,
              alignment: Alignment.topCenter,
              child: const Icon(Icons.location_on,
                  size: 36, color: BrandColors.deepViolet),
            ),
          if (userPoint != null)
            Marker(
              point: userPoint,
              width: 48,
              height: 48,
              child: _Avatar(initials: initials),
            ),
        ]),
        const MapAttribution(),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: BrandColors.brandGradient,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style:
            const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      ),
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
  const ClockOutsideLocationSheet(
      {required this.action,
      required this.distance,
      required this.office,
      required this.policy,
      super.key});

  final ClockAction action;
  final double distance;
  final AttendanceOffice office;
  final String policy;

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
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                ),
                const SizedBox(width: 4),
                Text('You are out of range',
                    style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.wrong_location_outlined,
                    size: 48, color: theme.colorScheme.error),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              noteRequired
                  ? 'You are $where. Allowed radius: $radius. Add a note to submit an attendance request for manager approval.'
                  : canContinue
                      ? 'You are $where. Allowed radius: $radius. Your attendance will include an outside location flag.'
                      : 'You are $where. Allowed radius: $radius. Move closer and check again.',
              style: theme.textTheme.bodyMedium,
            ),
            if (noteRequired) ...[
              const SizedBox(height: 16),
              TextField(
                key: const Key('clock.outsideNote'),
                controller: _note,
                maxLength: 500,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Notes *',
                  hintText: 'e.g. Meeting at the client office',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (canContinue)
              FilledButton(
                onPressed: noteRequired && _note.text.trim().isEmpty
                    ? null
                    : () => Navigator.pop(
                        context, _OutOfRangeResult.proceed(_note.text.trim())),
                child: Text(widget.action == ClockAction.clockIn
                    ? 'Continue Clock In'
                    : 'Continue Clock Out'),
              )
            else
              FilledButton(
                onPressed: () =>
                    Navigator.pop(context, const _OutOfRangeResult.recheck()),
                child: const Text('Recheck location'),
              ),
            if (canContinue) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const _OutOfRangeResult.recheck()),
                child: const Text('Recheck location'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
