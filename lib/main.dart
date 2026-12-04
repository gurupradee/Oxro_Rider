import 'package:flutter/material.dart';

import 'data/demo_partner_repository.dart';
import 'oxro_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(OxroPartnerApp(repository: DemoPartnerRepository()));
}
