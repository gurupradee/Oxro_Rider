import 'package:flutter/material.dart';
import '../ui/oxro_localization.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens real Google Maps directions; route length and ETA come from Maps.
/// Android can open Google Maps; Chrome opens the Maps website.
/// Sample locations are all inside Namakkal, Tamil Nadu.
class MapsLauncher {
  MapsLauncher._();

  static Future<void> navigateTo(
    BuildContext context,
    String destination, {
    String? origin,
  }) async {
    final params = <String, String>{
      'api': '1',
      if (origin != null && origin.trim().isNotEmpty) 'origin': origin,
      'destination': destination,
      'travelmode': 'driving',
      'dir_action': 'navigate',
    };
    final uri = Uri.https('www.google.com', '/maps/dir/', params);
    try {
      var opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) opened = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!opened && context.mounted) {
        _showError(context);
      }
    } catch (_) {
      if (context.mounted) _showError(context);
    }
  }

  static void _showError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: OxroText('Could not open Google Maps. Please check your browser or Maps app.')),
    );
  }
}
