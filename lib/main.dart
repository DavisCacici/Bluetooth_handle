import 'dart:async';
import 'package:bluetooth_handle/bluetooth_monitor.dart';
import 'package:bluetooth_handle/bluetooth_priority_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'bluetooth_priority_provider.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // initializeService();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BluetoothPriorityManager()),
      ],
      child: const MyApp(),
    ),
  );

  // runApp(const MyApp());
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart, // Must be a top-level or static function
      autoStart: true,
      isForegroundMode: true,
      initialNotificationTitle: "Bluetooth Monitor",
      initialNotificationContent: "Monitoraggio dispositivi in corso",
      // foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart, // Must be a top-level or static function
      onBackground: onIosBackground, // Must be a top-level or static function
    ),
  );
  service.startService();
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  final BluetoothMonitor monitor = BluetoothMonitor();

  // Per Android: mantieni il servizio in foreground
  if (service is AndroidServiceInstance) {
    service.setForegroundNotificationInfo(
      title: "Bluetooth Monitor",
      content: "Monitoraggio attivo",
    );
  }

  // Controllo periodico ogni 30 secondi
  Timer.periodic(Duration(seconds: 30), (timer) async {
    await monitor.checkConnectedDevices();
  });

  // Ascolta eventi di connessione in tempo reale
  FlutterBluePlus.adapterState.listen((state) async {
    if (state == BluetoothAdapterState.on) {
      await monitor.monitorIncomingConnections();
    }
  });
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bluetooth Priority',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const BluetoothPriorityScreen(),
    );
  }
}
