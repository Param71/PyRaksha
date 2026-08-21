import 'dart:async';
import 'dart:html' as html;
import 'package:flutter/foundation.dart';

class DeviceImagePicker {
  static const int maxFileSizeBytes = 2 * 1024 * 1024; // 2 MB limit

  static Future<String?> pickAndCompressImage() async {
    final completer = Completer<String?>();

    try {
      final html.FileUploadInputElement uploadInput = html.FileUploadInputElement();
      uploadInput.accept = 'image/*';
      uploadInput.click();

      uploadInput.onChange.listen((e) {
        final files = uploadInput.files;
        if (files == null || files.isEmpty) {
          completer.complete(null);
          return;
        }

        final file = files[0];

        // 1. Strict Size Limit: Reject files larger than 2MB
        if (file.size > maxFileSizeBytes) {
          final double sizeMb = (file.size / (1024 * 1024));
          html.window.alert('⚠️ Image size (${sizeMb.toStringAsFixed(1)} MB) exceeds 2 MB limit.\nPlease select a smaller image.');
          completer.complete(null);
          return;
        }

        final reader = html.FileReader();
        reader.readAsDataUrl(file);

        reader.onLoadEnd.listen((_) {
          final rawDataUrl = reader.result as String?;
          if (rawDataUrl == null) {
            completer.complete(null);
            return;
          }

          // 2. Downscale and Square Crop on HTML5 Canvas (360x360 @ 0.82 quality)
          // Produces a lightweight ~40-80 KB image payload to protect DB storage
          final img = html.ImageElement();
          img.src = rawDataUrl;

          img.onLoad.listen((_) {
            try {
              final canvas = html.CanvasElement(width: 360, height: 360);
              final ctx = canvas.context2D;

              final double srcWidth = img.width!.toDouble();
              final double srcHeight = img.height!.toDouble();
              final double size = srcWidth < srcHeight ? srcWidth : srcHeight;
              final double srcX = (srcWidth - size) / 2;
              final double srcY = (srcHeight - size) / 2;

              ctx.drawImageScaledFromSource(img, srcX, srcY, size, size, 0, 0, 360, 360);
              final compressedDataUrl = canvas.toDataUrl('image/jpeg', 0.82);
              completer.complete(compressedDataUrl);
            } catch (err) {
              debugPrint('[DeviceImagePicker] Canvas compression error: $err');
              completer.complete(rawDataUrl);
            }
          });

          img.onError.listen((_) {
            completer.complete(rawDataUrl);
          });
        });
      });
    } catch (e) {
      debugPrint('[DeviceImagePicker] File picker error: $e');
      completer.complete(null);
    }

    return completer.future;
  }
}
