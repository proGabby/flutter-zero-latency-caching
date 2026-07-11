# Companion Demo: Zero-Latency Generative UI Caching in Flutter

This repository is the official companion code for the article:  
**"Engineering zero-latency AI asset delivery in Flutter with WebSockets and precacheImage"**

It demonstrates how to decouple **asynchronous asset arrival** from **UI overlay presentation** in Flutter applications when dealing with generative AI asset latencies (e.g. image generation taking 3 to 10 seconds).

---

## Features & Project Structure

The project is structured modularly so readers can easily trace each implementation step described in the article:

*   **[`lib/main.dart`](lib/main.dart)**: Standard app entry point wrapping the root widget in a Riverpod `ProviderScope`.
*   **[`lib/app.dart`](lib/app.dart)**: Contains the main `MaterialApp` widget, setting up `rootNavigatorKey` to allow context-free dialog presentation from background handlers.
*   **[`lib/services/global_socket_provider.dart`](lib/services/global_socket_provider.dart)**: Implements the `GlobalSocketNotifier` provider. It watches user authentication lifecycles and simulates background socket event handling, pre-caching, and overlay execution.
*   **[`lib/widgets/banner_dialog.dart`](lib/widgets/banner_dialog.dart)**: Implements the responsive, constrained overlay widget adhering to the layout tips discussed in the article.
*   **[`lib/views/demo_home_page.dart`](lib/views/demo_home_page.dart)**: The main playground view allowing you to toggle user logins and trigger the split-test simulations.

---

## Interactive Comparison Playground

Once running, the application allows you to test two different rendering methods:

### Option A: Direct Load (No Caching)
*   **How it behaves**: Immediately displays the dialog container once the simulated AI asset URL arrives.
*   **The result**: A visible loading spinner or layout shift occurs *inside* the dialog box while the image downloads over the network.

### Option B: Smart Caching (Decoupled & Cached)
*   **How it behaves**: Intercepts the arrival of the event, keeps the client in a loading state, calls `precacheImage` in the background to warm the asset inside Flutter's `ImageCache`, and then fires the dialog overlay.
*   **The result**: Zero rendering latency—the modal and its dynamic image display instantly.

---

## Getting Started

### Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (>= 3.4.3)
*   An emulator, simulator, or physical device connected

### Running the App

#### 1. Start the Socket.io Server
Ensure you have [Node.js](https://nodejs.org/) installed. Navigate to the `server` directory, install dependencies, and start the local server:
```bash
cd server
npm install
npm run dev # or npm start
```
The server will start listening on `http://localhost:8080`.

#### 2. Configure the Socket Host IP in Flutter
Before running the Flutter client, open [`lib/services/global_socket_provider.dart`](lib/services/global_socket_provider.dart) and configure the `host` variable depending on your target platform:

* **iOS Simulator / Web / Desktop**: Defaults to `localhost`. Works out of the box.
* **Android Emulator**: Defaults to `10.0.2.2`. Works out of the box.
* **Physical iOS / Android Devices**: Replace `[IP_ADDRESS]` with your computer's local IP address (e.g., `192.168.0.102`). Ensure both the device and the computer are connected to the same Wi-Fi network.

```dart
final host = (!kIsWeb && Platform.isAndroid) ? '10.0.2.2' : 'localhost'; // Or your local IP
```

#### 3. Launch the Flutter Client
Open a new terminal window or tab, install the Flutter package dependencies, and launch the application on your target simulator or device:
```bash
flutter pub get
flutter run
```


