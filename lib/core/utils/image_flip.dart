import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show Uint8List;

/// Horizontally flips an image file in-place using `dart:ui` (no extra
/// image-processing package needed). Re-encodes the result as PNG bytes and
/// overwrites the original file.
///
/// Use this after capturing a front-camera selfie so the saved image matches
/// the real-world orientation instead of the camera's mirror. All downstream
/// consumers (confirmation preview, KYC submission, face match, admin review)
/// then see the un-mirrored version.
///
/// Safe to call on any image format the platform decoder accepts — the bytes
/// are re-encoded to PNG. The file extension on disk is left as-is; backends
/// that sniff magic bytes detect PNG correctly regardless of the `.jpg`
/// extension.
Future<bool> unmirrorImageFile(File file) async {
  try {
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final width = image.width.toDouble();

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    // Flip around the vertical centerline: translate by width, then scale x by -1.
    canvas.translate(width, 0);
    canvas.scale(-1, 1);
    canvas.drawImage(image, ui.Offset.zero, ui.Paint());

    final picture = recorder.endRecording();
    final flipped = await picture.toImage(image.width, image.height);
    final byteData = await flipped.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    image.dispose();
    flipped.dispose();
    if (byteData == null) return false;

    final Uint8List png = byteData.buffer.asUint8List();
    await file.writeAsBytes(png, flush: true);
    return true;
  } catch (_) {
    // Non-fatal — leave the original file in place if anything fails.
    return false;
  }
}
