import 'package:flutter/material.dart';

import 'app/app_shell.dart';
import 'app/service_locator.dart';
import 'features/networks/data/repositories/networks_repository.dart';
import 'features/sessions/data/repositories/sessions_repository.dart';

void main() {
  configureDependencies();
  runApp(const DormNetApp());
}

class DormNetApp extends StatelessWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;

  const DormNetApp({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
  });

  @override
  Widget build(BuildContext context) {
    configureDependencies();
    return MaterialApp(
      title: 'NetScope',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: AppShell(
        networksRepository: networksRepository,
        sessionsRepository: sessionsRepository,
      ),
    );
  }
}
