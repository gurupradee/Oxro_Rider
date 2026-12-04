import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class DemoPhotos {
  DemoPhotos({ImagePicker? picker}) : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;

  Future<String?> capture(
    String orderId,
    ImageSource source, {
    CameraDevice preferredCamera = CameraDevice.rear,
  }) async {
    final selected = await _picker.pickImage(
      source: source,
      preferredCameraDevice: preferredCamera,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 82,
    );
    return selected == null ? null : _store(orderId, selected);
  }

  Future<String?> recover(String orderId) async {
    final response = await _picker.retrieveLostData();
    final files = response.files;
    return files == null || files.isEmpty ? null : _store(orderId, files.first);
  }

  Future<String> _store(String orderId, XFile image) async {
    final directory = await getApplicationSupportDirectory();
    final name =
        'oxro-proof-${orderId.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '')}.jpg';
    await File(
      '${directory.path}/$name',
    ).writeAsBytes(await image.readAsBytes());
    return name;
  }

  Future<String?> captureProfile(ImageSource source) async {
    final selected = await _picker.pickImage(source: source,
      preferredCameraDevice: CameraDevice.front, maxWidth: 720, maxHeight: 720, imageQuality: 78);
    if (selected == null) return null;
    final id = 'profile-${DateTime.now().microsecondsSinceEpoch}';
    if (kIsWeb) {
      final key = 'oxro-profile-photo-$id';
      await SharedPreferencesAsync().setString(key, base64Encode(await selected.readAsBytes()));
      return key;
    }
    return _store(id, selected);
  }

  Future<Uint8List?> read(String ref) async {
    if (ref.startsWith('oxro-profile-photo-')) {
      final raw = await SharedPreferencesAsync().getString(ref);
      return raw == null ? null : base64Decode(raw);
    }
    if (kIsWeb) return null;
    if (!RegExp(r'^oxro-proof-[A-Za-z0-9-]+\.jpg$').hasMatch(ref)) return null;
    final directory = await getApplicationSupportDirectory();
    final file = File('${directory.path}/$ref');
    return await file.exists() ? file.readAsBytes() : null;
  }
}
