import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Toma fotos con la cámara o las elige de la galería, ya comprimidas.
class CamaraServicio {
  static final _picker = ImagePicker();

  static Future<Uint8List?> tomarFoto() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 72,
      maxWidth: 1600,
      preferredCameraDevice: CameraDevice.rear,
    );
    return f?.readAsBytes();
  }

  static Future<List<Uint8List>> elegirDeGaleria({int limite = 5}) async {
    final fs = await _picker.pickMultiImage(imageQuality: 72, maxWidth: 1600, limit: limite);
    return Future.wait(fs.take(limite).map((f) => f.readAsBytes()));
  }
}
