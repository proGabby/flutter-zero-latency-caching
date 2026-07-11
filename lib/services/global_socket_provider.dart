import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;

// Stub model to match article definitions
class UserModel {
  final String id;
  final String name;
  UserModel({required this.id, required this.name});
}

// Stub auth state to match article definitions
class AuthState {
  final UserModel? loggedInUser;
  AuthState({this.loggedInUser});
}

class AuthProviderNotifier extends StateNotifier<AuthState> {
  AuthProviderNotifier() : super(AuthState());

  void login(String id, String name) {
    state = AuthState(loggedInUser: UserModel(id: id, name: name));
  }

  void logout() {
    state = AuthState(loggedInUser: null);
  }
}

final authStateProvider =
    StateNotifierProvider<AuthProviderNotifier, AuthState>((ref) {
  return AuthProviderNotifier();
});

// Global navigator key to allow context-free dialog presentation
final rootNavigatorKey = GlobalKey<NavigatorState>();

class GlobalSocketState {
  final bool isConnected;
  final String? error;
  final String statusMessage;

  GlobalSocketState({
    this.isConnected = false,
    this.error,
    this.statusMessage = 'Offline (Log in to connect)',
  });

  GlobalSocketState copyWith({
    bool? isConnected,
    String? error,
    String? statusMessage,
  }) {
    return GlobalSocketState(
      isConnected: isConnected ?? this.isConnected,
      error: error,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class GlobalSocketNotifier extends StateNotifier<GlobalSocketState> {
  final Ref ref;
  socket_io.Socket? _socket;

  GlobalSocketNotifier(this.ref) : super(GlobalSocketState()) {
    // Listen to changes in authStateProvider to connect or disconnect
    ref.listen<UserModel?>(
      authStateProvider.select((state) => state.loggedInUser),
      (previous, next) {
        if (next != null) {
          connect(next.id);
        } else {
          disconnect();
        }
      },
    );

    // Initial check
    Future.microtask(() {
      final currentUser = ref.read(authStateProvider).loggedInUser;
      if (currentUser != null) {
        connect(currentUser.id);
      }
    });
  }

  void connect(String userId) {
    disconnect(); // Ensure any old connection is closed

    // Use 10.0.2.2 for Android Emulator, localhost for iOS Simulators / Web / Desktop.
    // If testing on a physical mobile device (Android or iOS), replace this with your computer's local IP address (e.g., '192.168.0.102').
    final host = (!kIsWeb && Platform.isAndroid) ? '[IP_ADDRESS]' : 'localhost';
    final url = 'http://$host:8080';

    try {
      _socket = socket_io.io(
          url,
          socket_io.OptionBuilder()
              .setTransports(['websocket'])
              .disableAutoConnect()
              .build());

      debugPrint('Connecting to Socket.io server: $url');

      _socket!.onConnect((_) {
        debugPrint('Socket.io connection established');
        state = state.copyWith(
          isConnected: true,
          statusMessage: 'Connected to WebSocket server',
        );
      });

      _socket!.onDisconnect((_) {
        debugPrint('Socket.io connection closed');
        state = state.copyWith(
          isConnected: false,
          statusMessage: 'Disconnected from server',
        );
      });

      _socket!.onConnectError((err) {
        debugPrint('Socket.io connection error: $err');
        state = state.copyWith(
          isConnected: false,
          statusMessage: 'Connection error. Is backend running?',
        );
      });

      _socket!.on('connection_established', (data) {
        debugPrint('Received connection_established payload: $data');
      });

      _socket!.on('status_update', (data) {
        debugPrint('Received status_update: $data');
        if (data is Map && data.containsKey('status')) {
          state = state.copyWith(statusMessage: data['status'] as String);
        }
      });

      _socket!.on('banner_updated', (data) async {
        try {
          if (data is Map && data.containsKey('bannerUrl')) {
            final imageUrl = "${AppConfig.imageBaseUrl}/${data['bannerUrl']}";
            if (imageUrl.isNotEmpty) {
              state = state.copyWith(
                  statusMessage: 'AI Generation complete! Image URL received.');
              await _precacheAndShowBanner(imageUrl);
            }
          }
        } catch (e) {
          Talker().error('Error parsing global banner socket event: $e');
        }
      });

      _socket!.connect();
    } catch (e) {
      debugPrint('Failed to initialize Socket.io client: $e');
      state = state.copyWith(
        isConnected: false,
        statusMessage: 'Connection initialization failed: $e',
      );
    }
  }

  // Sends the generation trigger event to the server
  void simulateSocketBannerUpdated() {
    if (_socket == null || !_socket!.connected) {
      state = state.copyWith(
          statusMessage: 'Error: WebSocket not connected. Please log in.');
      return;
    }

    state = state.copyWith(
      statusMessage: 'Sending request to WebSocket server...',
    );

    _socket!.emit('request_generation');
  }

  void _showBannerModal(String imageUrl) {
    final context = rootNavigatorKey.currentContext;
    if (context == null) {
      debugPrint('Cannot show global banner modal: Context is null');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          backgroundColor: Colors.transparent,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.0),
                  color: Colors.transparent,
                ),
                padding: const EdgeInsets.only(bottom: 8, top: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.7,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12.0),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const SizedBox(
                              height: 200,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox(
                              height: 200,
                              child: Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -12,
                right: -12,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: const CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.red,
                    child: Icon(Icons.close, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.off('connection_established');
      _socket!.off('status_update');
      _socket!.off('banner_updated');
      _socket!.disconnect();
      _socket!.close();
      _socket = null;
    }

    state = GlobalSocketState(
      isConnected: false,
      statusMessage: 'Offline (Log in to connect)',
    );
    debugPrint('Global Socket disconnected');
  }

  Future<void> _precacheAndShowBanner(String imageUrl) async {
    final context = rootNavigatorKey.currentContext;
    if (context != null) {
      try {
        state = state.copyWith(
            statusMessage: 'Pre-caching asset into memory (ImageCache)...');
        // Fetch, decode, and store the asset in cache memory
        if (context.mounted) {
          await precacheImage(NetworkImage(imageUrl), context);
        }
        state = state.copyWith(
            statusMessage: 'Caching complete! Image ready in memory.');
      } catch (e) {
        Talker().error('Failed to pre-cache image: $e');
        state = state.copyWith(statusMessage: 'Failed to pre-cache image.');
      }
    }
    // Safe to present: image asset is now warm in memory
    _showBannerModal(imageUrl);
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}

final globalSocketProvider =
    StateNotifierProvider<GlobalSocketNotifier, GlobalSocketState>((ref) {
  return GlobalSocketNotifier(ref);
});

// AppConfig and Talker mock classes to match article structure without compile errors
class AppConfig {
  static const String imageBaseUrl = 'https://images.unsplash.com';
}

class Talker {
  void error(String message) {
    debugPrint('[Talker Error] $message');
  }

  void debug(String message) {
    debugPrint('[Talker Debug] $message');
  }
}
