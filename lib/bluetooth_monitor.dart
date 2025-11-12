import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BluetoothMonitor {
  final Map<String, List<BluetoothDevice>> allowedDevices = {};
  final List<String> groupDevices = [];

  BluetoothMonitor() {
    _init();
  }

  Future<void> _init() async {
    // Inizializza il monitoraggio dei dispositivi Bluetooth
    final prefs = await SharedPreferences.getInstance();
    groupDevices.addAll(prefs.getStringList('bluetooth_group') ?? []);
    final bondedDevices = await FlutterBluePlus.bondedDevices.timeout(
      const Duration(seconds: 5),
    );
    for (String group in groupDevices) {
      final groupDevices = prefs.getStringList(group) ?? [];
      allowedDevices[group] = bondedDevices
          .where((d) => groupDevices.contains(d.id.toString()))
          .toList();
    }
  }

  Future<void> checkConnectedDevices() async {
    try {
      List<BluetoothDevice> connectedDevices = FlutterBluePlus.connectedDevices;

      for (BluetoothDevice device in connectedDevices) {
        if (!_isDeviceAllowed(device)) {
          await _handleUnauthorizedDevice(device);
        }
      }
    } catch (e) {
      print("Background check error: $e");
    }
  }

  Future<void> monitorIncomingConnections() async {
    FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult result in results) {
        if (!_isDeviceAllowed(result.device)) {
          _preventConnection(result.device);
        }
      }
    });

    for (BluetoothDevice device in FlutterBluePlus.connectedDevices) {
      if (!_isDeviceAllowed(device)) {
        await _handleUnauthorizedDevice(device);
      }
    }
  }

  bool _isDeviceAllowed(BluetoothDevice device) {
    for (var group in allowedDevices.values) {
      int index = group.indexWhere((d) => d.id == device.id);
      if (index != -1) {
        // Check if any previous device in the group is connected
        for (int i = 0; i < index; i++) {
          if (FlutterBluePlus.connectedDevices
              .any((d) => d.id == group[i].id)) {
            return false;
          }
        }
        return true;
      }
    }
    return true;
  }

  Future<void> _handleUnauthorizedDevice(BluetoothDevice device) async {
    try {
      await device.disconnect();
      // await FlutterBluePlus.cancelDeviceConnection(device.id);
      // await device.disconnectAndRequest();

      // Registra l'evento (puoi salvare su database o inviare al server)
      print("Dispositivo bloccato: ${device.name} - ${device.id}");
    } catch (e) {
      print("Errore disconnessione: $e");
    }
  }

  Future<void> _preventConnection(BluetoothDevice device) async {
    try {
      await device.connectionState
          .firstWhere((state) => state == BluetoothConnectionState.connected);

      if (!_isDeviceAllowed(device)) {
        await _handleUnauthorizedDevice(device);
      }
    } catch (e) {
      print("Prevenzione connessione fallita: $e");
    }
  }
}
