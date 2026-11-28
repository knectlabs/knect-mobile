import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/knect_tokens.dart';
import '../../shell/signed_in_scope.dart';

Uint8List prepareProfilePhoto(Uint8List bytes) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {
    throw const FormatException('Use a JPG, PNG or WebP photo.');
  }
  if (decoded == null) {
    throw const FormatException('Use a JPG, PNG or WebP photo.');
  }
  final oriented = img.bakeOrientation(decoded);
  return Uint8List.fromList(img.encodeJpg(oriented, quality: 92));
}

class ProfilePhotoScreen extends StatefulWidget {
  const ProfilePhotoScreen({this.picker, super.key});
  final ImagePicker? picker;

  @override
  State<ProfilePhotoScreen> createState() => _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends State<ProfilePhotoScreen> {
  bool _busy = false;
  String? _error;
  Uint8List? _photo;

  Future<void> _choose(ImageSource source) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final photo = await (widget.picker ?? ImagePicker()).pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
      );
      if (photo == null) return;
      final prepared =
          await compute(prepareProfilePhoto, await photo.readAsBytes());
      if (mounted) setState(() => _photo = prepared);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = switch (error.code) {
              'camera_access_denied' ||
              'photo_access_denied' =>
                'Allow camera or photo access in app settings, then try again.',
              _ => 'The photo could not be opened. Please try again.',
            });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'The photo could not be opened. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final bytes = _photo;
    if (_busy || bytes == null) return;
    final api = context.read<ApiClient>();
    final profile = context.read<ProfileCubit>();
    final today = context.read<TodayCubit>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.dio.post('/face/profile-photo',
          data: FormData.fromMap({
            'file': MultipartFile.fromBytes(bytes,
                filename: 'profile-photo.jpg',
                contentType: DioMediaType('image', 'jpeg')),
          }));
      await Future.wait([profile.load(), today.load()]);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = apiFailureOf(error).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile photo')),
        body: ListView(padding: KnectSpacing.page, children: [
          if (_photo == null)
            Icon(Icons.account_circle_outlined,
                size: 88, color: Theme.of(context).colorScheme.primary)
          else
            ClipRRect(
                borderRadius: BorderRadius.circular(KnectRadius.card),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.memory(_photo!,
                      key: const Key('profile.photoPreview'),
                      fit: BoxFit.contain),
                )),
          const SizedBox(height: KnectSpacing.xxl),
          Text(_photo == null ? 'Add your profile photo' : 'Check your photo',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: KnectSpacing.sm),
          const Text(
              'Face the camera in good light. Keep your whole face visible and make sure no other faces appear.'),
          const SizedBox(height: KnectSpacing.xxl),
          if (_error != null) ...[
            Semantics(
                liveRegion: true,
                child: Text(_error!,
                    key: const Key('profile.photoError'),
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: KnectSpacing.xl),
          ],
          if (_photo != null) ...[
            FilledButton(
                onPressed: _busy ? null : _save,
                key: const Key('profile.savePhoto'),
                child: Text(_busy ? 'Saving photo...' : 'Save photo')),
            const SizedBox(height: KnectSpacing.md),
          ],
          OutlinedButton.icon(
              onPressed: _busy ? null : () => _choose(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label:
                  Text(_photo == null ? 'Take profile photo' : 'Retake photo')),
          const SizedBox(height: KnectSpacing.md),
          OutlinedButton.icon(
              onPressed: _busy ? null : () => _choose(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose from gallery')),
          if (_busy)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator())),
        ]),
      );
}
