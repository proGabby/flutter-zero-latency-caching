import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'views/demo_home_page.dart';
import 'services/global_socket_provider.dart';

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch globalSocketProvider to instantiate it at startup
    ref.watch(globalSocketProvider);

    return MaterialApp(
      title: 'Generative UI Caching Demo',
      navigatorKey: rootNavigatorKey, // Connect rootNavigatorKey for context-free overlays
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const DemoHomePage(),
    );
  }
}
