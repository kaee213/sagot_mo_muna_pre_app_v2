import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'state/providers.dart';

class SagotApp extends ConsumerStatefulWidget {
  const SagotApp({super.key});

  @override
  ConsumerState<SagotApp> createState() => _SagotAppState();
}

class _SagotAppState extends ConsumerState<SagotApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter(ref.read(appStoreProvider));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Sagot Mo Muna Pre',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
