import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BluetoothPriorityManager extends ChangeNotifier {
  List<BluetoothDevice> _pairedDevices = [];
  Map<String, List<BluetoothDevice>> _priorityGroups = {};
  Map<String, BluetoothConnectionState> _connectionStates = {};

  List<BluetoothDevice> get pairedDevices => _pairedDevices;
  Map<String, List<BluetoothDevice>> get priorityGroups => _priorityGroups;
  bool get isLoading => _pairedDevices.isEmpty && _priorityGroups.isEmpty;

  BluetoothPriorityManager() {
    _init();
  }

  Future<void> _init() async {
    await _loadPairedDevices();
    await _loadPriorityGroups();
    _setupConnectionListeners();
  }

  Future<void> _loadPairedDevices() async {
    try {
      // 1. Verifica se il Bluetooth è disponibile
      if (!await FlutterBluePlus.isSupported) {
        throw Exception('Bluetooth non supportato');
      }

      // 2. Richiedi permessi runtime (Android 6.0+)
      await _requestPermissions();

      // 3. Attiva il Bluetooth se spento
      if (!await FlutterBluePlus.isOn) {
        await FlutterBluePlus.turnOn();
      }

      // 4. Ottieni dispositivi con timeout
      List<BluetoothDevice> devices = await _getBondedDevicesWithRetry();

      _pairedDevices = devices;
      notifyListeners();
    } catch (e) {
      debugPrint('Errore caricamento dispositivi: $e');
      _pairedDevices = [];
      notifyListeners();
      // rethrow;
    }
  }

  Future<void> _requestPermissions() async {
    if (Platform.isAndroid) {
      // Android 12+ richiede BLUETOOTH_CONNECT
      var status = await Permission.bluetoothConnect.request();
      if (status.isGranted) {
        return;
      } else if (status.isPermanentlyDenied) {
        // L'utente ha negato permanentemente il permesso
        await openAppSettings(); // Apre le impostazioni per consentire l'utente di modificare i permessi
      }
    }
  }

  Future<List<BluetoothDevice>> _getBondedDevicesWithRetry(
      {int retries = 3}) async {
    for (int i = 0; i < retries; i++) {
      try {
        return await FlutterBluePlus.bondedDevices.timeout(
          const Duration(seconds: 5),
        );
      } catch (e) {
        if (i == retries - 1) rethrow;
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    return [];
  }

  Future<void> _loadPriorityGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final groupNames = prefs.getStringList('bluetooth_group') ?? [];
    _priorityGroups = Map.fromEntries(groupNames.map((name) {
      final devices = prefs.getStringList(name) ?? [];
      return MapEntry(
        name,
        devices
            .map(
                (id) => _pairedDevices.firstWhere((d) => d.id.toString() == id))
            .whereType<BluetoothDevice>()
            .toList(),
      );
    }));

    // Trova dispositivi non assegnati a nessun gruppo
    final groupedDeviceIds = _priorityGroups.values
        .expand((list) => list.map((d) => d.id.toString()))
        .toSet();
    final ungroupedDevices = _pairedDevices
        .where((d) => !groupedDeviceIds.contains(d.id.toString()))
        .toList();

    if (ungroupedDevices.isNotEmpty) {
      _priorityGroups['empty'] = ungroupedDevices;
    }

    notifyListeners();
  }

  void _setupConnectionListeners() {
    for (var device in _pairedDevices) {
      device.connectionState.listen((state) {
        _connectionStates[device.id.toString()] = state;
        notifyListeners();
      });
    }
  }

  Future<void> updatePriorityOrder(
      List<BluetoothDevice> newOrders, String nameGroup) async {
    final prefs = await SharedPreferences.getInstance();
    // Search for existing group
    final groupNames = prefs.getStringList('bluetooth_group') ?? [];
    // Save each group and its device list
    if (!groupNames.contains(nameGroup)) {
      groupNames.add(nameGroup);
      await prefs.setStringList('bluetooth_group', groupNames);
      await prefs.setStringList(
          nameGroup, newOrders.map((d) => d.id.toString()).toList());
    }
    refreshAll();

    notifyListeners();
  }

  Future<void> removeElementsGroup(
      String groupName, List<BluetoothDevice> devices) async {
    final prefs = await SharedPreferences.getInstance();
    if (_priorityGroups.containsKey(groupName)) {
      _priorityGroups[groupName]?.removeWhere((d) => devices.contains(d));
      await prefs.setStringList(groupName,
          _priorityGroups[groupName]!.map((d) => d.id.toString()).toList());
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    await _loadPairedDevices();
    await _loadPriorityGroups();
  }
}
