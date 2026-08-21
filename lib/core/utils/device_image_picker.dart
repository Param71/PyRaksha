import 'device_image_picker_mobile.dart'
    if (dart.library.html) 'device_image_picker_web.dart';

class DeviceImagePickerService {
  /// Opens native file picker, validates size (max 2MB), and compresses to 360x360 JPEG data URL
  static Future<String?> pickAndCompressImage() =>
      DeviceImagePicker.pickAndCompressImage();
}
