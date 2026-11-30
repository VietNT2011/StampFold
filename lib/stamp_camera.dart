import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'stamp_label.dart';

class StampCamera extends ChangeNotifier {
  CameraController? _controller;
  StampLabel? _issue;
  bool _active = false;
  bool _disposed = false;
  Future<void> _pending = Future<void>.value();

  CameraController? get controller => _active ? _controller : null;
  StampLabel? get issue => _issue;

  Future<void> setActive(bool active) {
    if (active == _active) return _pending;
    _active = active;
    return _pending = _pending.then((_) => _update());
  }

  void retry() {
    _issue = null;
    notifyListeners();
    _pending = _pending.then((_) => _update());
  }

  Future<XFile?> capture() {
    final picture = _pending.then<XFile?>((_) async {
      final camera = controller;
      return camera == null ? null : await camera.takePicture();
    });
    _pending = picture.then<void>((_) {}, onError: (Object error) {});
    return picture;
  }

  Future<void> _update() async {
    if (!_active) {
      final previous = _controller;
      if (previous != null) {
        _controller = null;
        if (!_disposed) notifyListeners();
        await _release(previous);
      }
      return;
    }
    if (_controller != null || _issue != null) return;

    CameraController? next;
    try {
      final cameras = await availableCameras();
      if (!_active) return;
      if (cameras.isEmpty) {
        _issue = StampLabel.noCamera;
        notifyListeners();
        return;
      }
      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      next = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await next.initialize();
    } catch (error) {
      if (next != null) await _release(next);
      if (_disposed) return;
      _issue = switch (error) {
        CameraException(
          code: 'CameraAccessDenied' ||
              'CameraAccessDeniedWithoutPrompt' ||
              'CameraAccessRestricted',
        ) =>
          StampLabel.cameraPermission,
        _ => StampLabel.cameraError,
      };
      notifyListeners();
      return;
    }
    if (!_active) {
      await _release(next);
      return;
    }
    _controller = next;
    notifyListeners();
  }

  Future<void> _release(CameraController controller) async {
    try {
      await controller.dispose();
    } on CameraException {
      // The operating system may have already closed the camera.
    } on PlatformException {
      // A native camera session may disappear when the app backgrounds.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(setActive(false));
    super.dispose();
  }
}

class StampCameraPreview extends StatelessWidget {
  const StampCameraPreview({super.key, required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<CameraValue>(
    valueListenable: controller,
    child: CameraPreview(controller),
    builder: (context, camera, preview) {
      final orientation =
          camera.lockedCaptureOrientation ?? camera.deviceOrientation;
      final landscape =
          orientation == DeviceOrientation.landscapeLeft ||
          orientation == DeviceOrientation.landscapeRight;
      return FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width:
              100 * (landscape ? camera.aspectRatio : 1 / camera.aspectRatio),
          height: 100,
          child: preview,
        ),
      );
    },
  );
}
