import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/global_socket_provider.dart';
import '../widgets/banner_dialog.dart';

class DemoHomePage extends ConsumerStatefulWidget {
  const DemoHomePage({super.key});

  @override
  ConsumerState<DemoHomePage> createState() => _DemoHomePageState();
}

class _DemoHomePageState extends ConsumerState<DemoHomePage> {
  bool _isGeneratingLocal = false;
  String _localStatus = 'Idle';

  // Option A: Direct load without caching (local simulated implementation)
  Future<void> _runOptionADirectLoad() async {
    setState(() {
      _isGeneratingLocal = true;
      _localStatus = 'AI Model generating custom asset (Stable Diffusion)...';
    });

    await Future.delayed(const Duration(seconds: 3));

    setState(() {
      _isGeneratingLocal = false;
      _localStatus = 'AI Generation complete! Loading image...';
    });

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return const BannerDialog(
          title: 'Option A: Direct Render (Visual Pop-In)',
          description:
              'Notice the spinner/blank box inside the modal as the image downloads over the network.',
          imageUrl:
              'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=600&auto=format&fit=crop&q=80',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final socketState = ref.watch(globalSocketProvider);
    final isLoggedIn = authState.loggedInUser != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generative UI Cache Demo'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            //Auth Status & Control
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      isLoggedIn
                          ? 'Logged In as: ${authState.loggedInUser!.name}'
                          : 'Logged Out (Socket Offline)',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isLoggedIn ? Colors.red[700] : Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        if (isLoggedIn) {
                          ref.read(authStateProvider.notifier).logout();
                        } else {
                          ref
                              .read(authStateProvider.notifier)
                              .login('user_101', 'John Doe');
                        }
                      },
                      child: Text(
                          isLoggedIn ? 'Log Out' : 'Log In (Connect Socket)'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Socket Connection & Caching Monitor
            Card(
              elevation: 2,
              color: Colors.deepPurple.withOpacity(0.05),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Pipeline Monitor',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isGeneratingLocal
                          ? _localStatus
                          : socketState.statusMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.deepPurple[800],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (_isGeneratingLocal ||
                        socketState.statusMessage.contains('...') ||
                        socketState.statusMessage.contains('generating') ||
                        socketState.statusMessage.contains('Pre-caching')) ...[
                      const SizedBox(height: 12),
                      const SizedBox(
                        width: 150,
                        child: LinearProgressIndicator(),
                      ),
                    ]
                  ],
                ),
              ),
            ),
            const Spacer(),

            // Explanation
            const Text(
              'Compare the rendering performance of dynamic images:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),

            // Option A Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _isGeneratingLocal || !isLoggedIn
                  ? null
                  : _runOptionADirectLoad,
              child: const Text(
                'Option A: Direct Load (No Caching)',
                style: TextStyle(fontSize: 15),
              ),
            ),
            const SizedBox(height: 16),

            // Option B Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              // Option B utilizes the actual globalSocketProvider event system
              onPressed: !isLoggedIn
                  ? null
                  : () {
                      ref
                          .read(globalSocketProvider.notifier)
                          .simulateSocketBannerUpdated();
                    },
              child: const Text(
                'Option B: Smart Caching (Decoupled)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
