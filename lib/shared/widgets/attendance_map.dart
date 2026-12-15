import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/brand/brand.dart';
import '../../core/theme/knect_tokens.dart';

/// A geographic point used by [AttendanceMap].
@immutable
class MapPoint {
  const MapPoint(this.latitude, this.longitude);
  final double latitude;
  final double longitude;

  LatLng get _latLng => LatLng(latitude, longitude);
}

/// Live Attendance map on Google Maps: office geofence circle, office pin and
/// the employee's current position as an initials marker.
///
/// Google draws its own required logo and legal link; nothing else is overlaid.
/// The map is display-only for UX. The API decides geofence validity.
class AttendanceMap extends StatefulWidget {
  const AttendanceMap({
    required this.initials,
    this.user,
    this.office,
    this.radiusMeters,
    this.bottomPadding = 0,
    super.key,
  });

  final MapPoint? user;
  final MapPoint? office;
  final double? radiusMeters;
  final String initials;

  /// Space reserved at the bottom (e.g. a summary card) so Google's logo and
  /// the camera fit stay visible above it.
  final double bottomPadding;

  @override
  State<AttendanceMap> createState() => AttendanceMapState();
}

class AttendanceMapState extends State<AttendanceMap> {
  GoogleMapController? _controller;
  BitmapDescriptor? _userIcon;
  String? _iconFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureUserIcon();
  }

  @override
  void didUpdateWidget(covariant AttendanceMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureUserIcon();
    if (oldWidget.user != widget.user || oldWidget.office != widget.office) {
      fitCamera();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _ensureUserIcon() async {
    if (_iconFor == widget.initials) return;
    _iconFor = widget.initials;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final icon = await _initialsMarker(widget.initials, ratio);
    if (mounted) setState(() => _userIcon = icon);
  }

  /// Frames the user and the office; zooms close when they are near.
  Future<void> fitCamera() async {
    final controller = _controller;
    if (controller == null) return;
    final points = [
      if (widget.user != null) widget.user!._latLng,
      if (widget.office != null) widget.office!._latLng,
    ];
    if (points.isEmpty) return;
    try {
      if (points.length == 1 || _distance(points[0], points[1]) < 150) {
        await controller
            .animateCamera(CameraUpdate.newLatLngZoom(points.first, 17));
      } else {
        await controller
            .animateCamera(CameraUpdate.newLatLngBounds(_bounds(points), 72));
      }
    } catch (_) {
      // The map may not be laid out yet; the initial camera already fits.
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.user ?? widget.office;
    if (center == null) {
      final colors = Theme.of(context).colorScheme;
      return ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Center(
          child: Icon(Icons.map_outlined,
              size: 48, color: colors.onSurfaceVariant),
        ),
      );
    }
    final office = widget.office;
    final radius = widget.radiusMeters;
    return GoogleMap(
      colorScheme: MapColorScheme.followSystem,
      initialCameraPosition: CameraPosition(target: center._latLng, zoom: 17),
      onMapCreated: (controller) {
        _controller = controller;
        fitCamera();
      },
      padding: EdgeInsets.only(bottom: widget.bottomPadding),
      mapToolbarEnabled: false,
      zoomControlsEnabled: false,
      myLocationButtonEnabled: false,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      buildingsEnabled: false,
      indoorViewEnabled: false,
      trafficEnabled: false,
      circles: {
        if (office != null && radius != null)
          Circle(
            circleId: const CircleId('office-radius'),
            center: office._latLng,
            radius: radius,
            fillColor: BrandColors.primaryViolet.withValues(alpha: 0.14),
            strokeColor: BrandColors.primaryViolet,
            strokeWidth: 2,
          ),
      },
      markers: {
        if (office != null)
          Marker(
            markerId: const MarkerId('office'),
            position: office._latLng,
            icon: BitmapDescriptor.defaultMarkerWithHue(258),
            consumeTapEvents: true,
          ),
        if (widget.user != null)
          Marker(
            markerId: const MarkerId('me'),
            position: widget.user!._latLng,
            icon: _userIcon ?? BitmapDescriptor.defaultMarker,
            anchor: const Offset(0.5, 0.5),
            zIndexInt: 2,
            consumeTapEvents: true,
          ),
      },
    );
  }
}

LatLngBounds _bounds(List<LatLng> points) {
  var south = points.first.latitude, north = south;
  var west = points.first.longitude, east = west;
  for (final p in points) {
    south = math.min(south, p.latitude);
    north = math.max(north, p.latitude);
    west = math.min(west, p.longitude);
    east = math.max(east, p.longitude);
  }
  return LatLngBounds(
      southwest: LatLng(south, west), northeast: LatLng(north, east));
}

double _distance(LatLng a, LatLng b) {
  const earth = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.latitude)) *
          math.cos(rad(b.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * earth * math.asin(math.sqrt(h));
}

/// Draws a 44dp violet circle with white initials and a white ring.
Future<BitmapDescriptor> _initialsMarker(String initials, double ratio) async {
  const logical = 44.0;
  final size = logical * ratio;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final center = Offset(size / 2, size / 2);
  canvas.drawCircle(center, size / 2, Paint()..color = Colors.white);
  canvas.drawCircle(
    center,
    size / 2 - 3 * ratio,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size, size),
        const [BrandColors.primaryViolet, BrandColors.deepViolet],
      ),
  );
  final text = TextPainter(
    text: TextSpan(
      text: initials.isEmpty ? '?' : initials,
      style: TextStyle(
        color: Colors.white,
        fontSize: 15 * ratio,
        fontWeight: FontWeight.w700,
        fontFamily: KnectTypography.fontFamily,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.round(), size.round());
  picture.dispose();
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return BitmapDescriptor.bytes(bytes!.buffer.asUint8List(),
      width: logical, height: logical);
}
