import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class DeviceImagePicker {
  static Future<String?> pickAndCompressImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 360,
        maxHeight: 360,
        imageQuality: 70,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64Image = base64Encode(bytes);
        // Add data URI scheme header so it matches the web version format
        final extension = image.name.split('.').last.toLowerCase();
        final mimeType = extension == 'png' ? 'image/png' : 'image/jpeg';
        return 'data:$mimeType;base64,$base64Image';
      }
    } catch (e) {
      print('Mobile Image Picker Error: $e');
    }
    return null;
  }
}
