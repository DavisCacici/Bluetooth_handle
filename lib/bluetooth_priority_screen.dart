import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';
import 'bluetooth_priority_provider.dart';
import 'paired_devices_list.dart';

class BluetoothPriorityScreen extends StatelessWidget {
  const BluetoothPriorityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BluetoothPriorityManager>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestione Priorità Bluetooth'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => manager.refreshAll(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Consumer<BluetoothPriorityManager>(
              builder: (context, manager, child) {
                if (manager.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return PairedDevicesList(
                  devices: manager.pairedDevices,
                  onDevicePressed: (device) {
                    _showPriorityDialog(context, device);
                  },
                  manager: manager,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showPriorityDialog(BuildContext context, BluetoothDevice device) {
    // final manager = context.read<BluetoothPriorityManager>();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Priorità per ${device.name}'),
        content: const Text('Seleziona la priorità per questo dispositivo'),
        actions: [
          TextField(
            decoration: const InputDecoration(labelText: 'Nome Gruppo'),
          ),
          // TextButton(
          // onPressed: () {
          //   final newPriority = [
          //     ...manager.priorityGroups,
          //     device.id.toString()
          //   ];
          //   manager.updatePriorityOrder(newPriority, 'Default Group');
          //   Navigator.pop(context);
          // },
          // child: const Text('Aggiungi a priorità'),
          // ),
        ],
      ),
    );
  }
}
