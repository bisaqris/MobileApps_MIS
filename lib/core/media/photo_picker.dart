import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

class PhotoPickException implements Exception {
  const PhotoPickException(this.message);

  final String message;

  @override
  String toString() => 'PhotoPickException: $message';
}

abstract interface class PhotoPicker {
  Future<PickedPhoto?> pickFromGallery();
}

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  static const maxBytes = 2 * 1024 * 1024;
  static const _extensions = {'jpg', 'jpeg', 'png', 'webp'};
  static const _mimeTypes = {'image/jpeg', 'image/png', 'image/webp'};

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return null;

    final name = file.name;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    final mime = file.mimeType?.toLowerCase();
    if (!_extensions.contains(ext) && !(mime != null && _mimeTypes.contains(mime))) {
      throw const PhotoPickException('Format foto harus JPG, PNG, atau WEBP.');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const PhotoPickException('Ukuran foto maksimal 2 MB.');
    }
    return PickedPhoto(bytes: bytes, name: name);
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());
