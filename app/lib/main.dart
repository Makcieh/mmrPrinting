import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'data/repositories/mmr_store.dart';
import 'ui/core/navigation/app_router.dart';
import 'ui/core/theme/app_theme.dart';

void main() {
  usePathUrlStrategy();
  runApp(const MmrPrintingApp());
}

class MmrPrintingApp extends StatefulWidget {
  const MmrPrintingApp({
    super.key,
    this.initialLocation = '/welcome',
    this.initialAsAdmin = false,
  });

  final String initialLocation;
  final bool initialAsAdmin;

  @override
  State<MmrPrintingApp> createState() => _MmrPrintingAppState();
}

class _MmrPrintingAppState extends State<MmrPrintingApp> {
  late final MmrStore _store;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _store = MmrStore(initialAsAdmin: widget.initialAsAdmin);
    _router = createMmrRouter(
      store: _store,
      initialLocation: widget.initialLocation,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MmrScope(
      store: _store,
      child: MaterialApp.router(
        title: 'MMR Printing — Tagum City',
        debugShowCheckedModeBanner: false,
        theme: buildMmrTheme(),
        routerConfig: _router,
      ),
    );
  }
}
