import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_text_styles.dart';
import '../../../../core/utils/image_flip.dart';

/// Which capture mode the KYC camera is in. Drives the on-screen guide shape,
/// which camera (front vs. back) to prefer, and the help copy.
enum KycCaptureMode { face, idFront, idBack }

/// Full-screen live camera with an overlay guide for KYC capture. Pushed by the
/// KYC form; returns the captured [File] via `Navigator.pop` (or null if the
/// user backs out). Ported from cebu_lgu's KycCameraView.
class KycCameraView extends StatefulWidget {
  final KycCaptureMode mode;
  const KycCameraView({super.key, required this.mode});

  @override
  State<KycCameraView> createState() => _KycCameraViewState();
}

class _KycCameraViewState extends State<KycCameraView>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  bool _initializing = true;
  bool _capturing = false;
  String? _error;
  FlashMode _flashMode = FlashMode.off;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      ctrl.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    setState(() {
      _initializing = true;
      _error = null;
    });
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _error = 'No camera available on this device.';
          _initializing = false;
        });
        return;
      }
      final preferred = widget.mode == KycCaptureMode.face
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final cam = _cameras.firstWhere(
        (c) => c.lensDirection == preferred,
        orElse: () => _cameras.first,
      );
      await _setController(cam);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to open the camera: $e';
        _initializing = false;
      });
    }
  }

  Future<void> _setController(CameraDescription cam) async {
    final ctrl = CameraController(
      cam,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    await ctrl.initialize();
    try {
      await ctrl.setFlashMode(_flashMode);
    } catch (_) {}
    if (!mounted) {
      await ctrl.dispose();
      return;
    }
    setState(() {
      _controller = ctrl;
      _initializing = false;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _controller == null) return;
    final current = _controller!.description.lensDirection;
    final next = _cameras.firstWhere(
      (c) => c.lensDirection != current,
      orElse: () => _cameras.first,
    );
    await _controller?.dispose();
    if (!mounted) return;
    setState(() => _initializing = true);
    await _setController(next);
  }

  Future<void> _toggleFlash() async {
    if (_controller == null) return;
    final next = _flashMode == FlashMode.off ? FlashMode.torch : FlashMode.off;
    try {
      await _controller!.setFlashMode(next);
      setState(() => _flashMode = next);
    } catch (_) {}
  }

  Future<void> _capture() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _capturing) return;
    setState(() => _capturing = true);
    try {
      final shot = await ctrl.takePicture();
      final file = File(shot.path);
      // Front-camera selfies come back mirrored on most devices. Flip the saved
      // file so the preview, KYC submission, and face match see the real-world
      // orientation.
      if (widget.mode == KycCaptureMode.face) {
        await unmirrorImageFile(file);
      }
      if (!mounted) return;
      await _showConfirmation(file);
    } catch (e) {
      if (!mounted) return;
      setState(() => _capturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Capture failed: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showConfirmation(File file) async {
    final accepted = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.95),
        pageBuilder: (_, _, _) => _CapturePreview(file: file, mode: widget.mode),
      ),
    );
    if (!mounted) return;
    if (accepted == true) {
      Navigator.of(context).pop(file);
    } else {
      try {
        await file.delete();
      } catch (_) {}
      if (!mounted) return;
      setState(() => _capturing = false);
    }
  }

  String get _helpCopy {
    switch (widget.mode) {
      case KycCaptureMode.face:
        return 'Center your face in the oval. Make sure you’re in good lighting.';
      case KycCaptureMode.idFront:
        return 'Fit the front of your ID inside the frame. Keep it flat and readable.';
      case KycCaptureMode.idBack:
        return 'Fit the back of your ID inside the frame. Keep it flat and readable.';
    }
  }

  String get _title {
    switch (widget.mode) {
      case KycCaptureMode.face:
        return 'Face Verification';
      case KycCaptureMode.idFront:
        return 'ID Front';
      case KycCaptureMode.idBack:
        return 'ID Back';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (_controller != null &&
                _controller!.value.isInitialized &&
                !_initializing)
              Positioned.fill(child: CameraPreview(_controller!)),
            if (_initializing)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            if (_error != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            if (_controller != null && _controller!.value.isInitialized)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _GuideOverlayPainter(mode: widget.mode),
                  ),
                ),
              ),

            // Top bar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    _iconBtn(Icons.close_rounded, () => Navigator.pop(context)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (widget.mode != KycCaptureMode.face)
                      _iconBtn(
                        _flashMode == FlashMode.off
                            ? Icons.flash_off_rounded
                            : Icons.flash_on_rounded,
                        _toggleFlash,
                      ),
                  ],
                ),
              ),
            ),

            // Help copy
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 72, 24, 0),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _helpCopy,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: Colors.white),
                  ),
                ),
              ),
            ),

            // Bottom bar: shutter + switch camera
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      SizedBox(
                        width: 48,
                        child: _cameras.length >= 2
                            ? _iconBtn(Icons.cameraswitch_rounded, _switchCamera)
                            : const SizedBox.shrink(),
                      ),
                      _shutter(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      );

  Widget _shutter() => GestureDetector(
        onTap: _capturing ? null : _capture,
        child: Container(
          width: 84,
          height: 84,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _capturing ? AppColors.primary : Colors.white,
            ),
            child: _capturing
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    ),
                  )
                : null,
          ),
        ),
      );
}

/// Paints a dim overlay with a cut-out guide (oval for face, rounded rect for
/// ID cards). The cut-out uses evenOdd fill so the camera preview shows through.
class _GuideOverlayPainter extends CustomPainter {
  final KycCaptureMode mode;
  _GuideOverlayPainter({required this.mode});

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Paint()..color = Colors.black.withValues(alpha: 0.55);
    final guide = _guideRect(size);
    final path = Path()..addRect(Offset.zero & size);

    if (mode == KycCaptureMode.face) {
      path.addOval(guide);
    } else {
      path.addRRect(RRect.fromRectAndRadius(guide, const Radius.circular(22)));
    }
    path.fillType = PathFillType.evenOdd;
    canvas.drawPath(path, scrim);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white.withValues(alpha: 0.95);

    if (mode == KycCaptureMode.face) {
      canvas.drawOval(guide, border);
    } else {
      canvas.drawRRect(
          RRect.fromRectAndRadius(guide, const Radius.circular(22)), border);
    }
  }

  Rect _guideRect(Size s) {
    if (mode == KycCaptureMode.face) {
      final w = s.width * 0.72;
      final h = w * 1.25;
      return Rect.fromCenter(
          center: Offset(s.width / 2, s.height * 0.48), width: w, height: h);
    }
    final w = s.width * 0.88;
    // PH gov ID cards are roughly credit-card sized (~1.586:1).
    final h = w / 1.586;
    return Rect.fromCenter(
        center: Offset(s.width / 2, s.height * 0.48), width: w, height: h);
  }

  @override
  bool shouldRepaint(covariant _GuideOverlayPainter old) => old.mode != mode;
}

/// Full-screen confirm/retake preview of a captured shot. Pops `true` to use the
/// photo, `false` to retake.
class _CapturePreview extends StatelessWidget {
  final File file;
  final KycCaptureMode mode;
  const _CapturePreview({required this.file, required this.mode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    mode == KycCaptureMode.face
                        ? 'Looks good?'
                        : 'Is the info readable?',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: Image.file(file, fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context, false),
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.white, size: 18),
                      label: const Text('Retake',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.5)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text('Use Photo',
                          style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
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
