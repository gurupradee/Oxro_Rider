import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/demo_photos.dart';
import '../data/rider_setup.dart';
import 'components.dart';

class RiderAvatar extends StatefulWidget {
  const RiderAvatar(this.reference, {super.key, required this.size});

  final String reference;
  final double size;

  @override
  State<RiderAvatar> createState() => _RiderAvatarState();
}

class _RiderAvatarState extends State<RiderAvatar> {
  late Future<Uint8List?>? _photo = _load(widget.reference);

  Future<Uint8List?>? _load(String reference) =>
      reference.isEmpty || reference == RiderSetup.demoSelfie
      ? null
      : DemoPhotos().read(reference);

  @override
  void didUpdateWidget(covariant RiderAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reference != widget.reference) {
      _photo = _load(widget.reference);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) {
      final photo = snapshot.connectionState == ConnectionState.done ? snapshot.data : null;
      return photo == null
          ? AssetPhoto(
              'rider',
              size: widget.size,
              radius: widget.size / 2,
              fallback: Icons.person,
            )
          : ClipOval(
              child: Image.memory(
                photo,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
              ),
            );
    },
  );
}
