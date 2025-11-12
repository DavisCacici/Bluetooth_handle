import 'package:bluetooth_handle/bluetooth_monitor.dart';
import 'package:bluetooth_handle/bluetooth_priority_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';

class PairedDevicesList extends StatefulWidget {
  final List<BluetoothDevice> devices;
  final Function(BluetoothDevice) onDevicePressed;
  final BluetoothPriorityManager manager;

  const PairedDevicesList({
    super.key,
    required this.devices,
    required this.onDevicePressed,
    required this.manager,
  });

  @override
  State<PairedDevicesList> createState() => _PairedDevicesListState();
}

class _PairedDevicesListState extends State<PairedDevicesList> {
  final BluetoothMonitor monitor = BluetoothMonitor();
  List<BluetoothDevice> devicesGroup = [];
  String nameGroup = '';
  Map<String, List<BluetoothDevice>> priorityGroups = {};

  @override
  void initState() {
    super.initState();
    // Initialize the devicesGroup with the current priority groups
    final manager = widget.manager;
    setState(() {
      priorityGroups = manager.priorityGroups;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Dispositivi Accoppiati',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showPriorityDialog(context),
            ),
          ],
        ),
        Expanded(
          child: _buildDeviceList(),
        ),
      ],
    );
  }

  Widget _buildDeviceList() {
    if (widget.manager.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // Collect all devices in groups except "empty"
    final groupedDevices = priorityGroups.entries
        .where((entry) => entry.key != "empty")
        .expand((entry) => entry.value)
        .toSet();

    // Find devices not in any group except "empty"
    final ungroupedDevices = widget.devices
        .where((device) => !groupedDevices.contains(device))
        .toList();

    return ListView(
      children: [
        // Render all groups except "empty"
        ...priorityGroups.entries
            .where((entry) => entry.key != "empty")
            .map((entry) {
          final groupName = entry.key;
          final devices = entry.value;

          return ExpansionTile(
            title: Row(children: [
              Text(groupName,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                  onPressed: () async {
                    await widget.manager
                        .removeElementsGroup(groupName, devicesGroup);
                    await widget.manager.refreshAll();
                  },
                  icon: const Icon(Icons.clear)),
            ]),
            children: devices.map((device) {
              final isPaired = devicesGroup.contains(device);
              return StreamBuilder<BluetoothConnectionState>(
                stream: device.connectionState,
                builder: (context, snapshot) {
                  final isConnected =
                      snapshot.data == BluetoothConnectionState.connected;

                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: ListTile(
                      leading: Icon(
                        Icons.bluetooth,
                        color: isConnected ? Colors.green : Colors.grey,
                      ),
                      title: Text(device.name),
                      subtitle: Text(device.id.toString()),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: isPaired,
                            onChanged: (value) async {
                              setState(() {
                                if (isPaired) {
                                  devicesGroup.remove(device);
                                } else {
                                  devicesGroup.add(device);
                                }
                              });
                            },
                          ),
                          Icon(
                            isConnected ? Icons.link_off : Icons.link,
                            color: isConnected ? Colors.green : Colors.red,
                          ),
                        ],
                      ),
                      selected: isConnected,
                      selectedTileColor: Colors.green.withOpacity(0.1),
                      onTap: () => widget.onDevicePressed(device),
                    ),
                  );
                },
              );
            }).toList(),
          );
        }),

        // Render ungrouped devices without box
        if (ungroupedDevices.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...ungroupedDevices.map((device) {
                final isPaired = devicesGroup.contains(device);
                return StreamBuilder<BluetoothConnectionState>(
                  stream: device.connectionState,
                  builder: (context, snapshot) {
                    final isConnected =
                        snapshot.data == BluetoothConnectionState.connected;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 0, vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          Icons.bluetooth,
                          color: isConnected ? Colors.green : Colors.grey,
                        ),
                        title: Text(device.name),
                        subtitle: Text(device.id.toString()),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: isPaired,
                              onChanged: (value) async {
                                setState(() {
                                  if (isPaired) {
                                    devicesGroup.remove(device);
                                  } else {
                                    devicesGroup.add(device);
                                  }
                                });
                              },
                            ),
                            Icon(
                              isConnected ? Icons.link_off : Icons.link,
                              color: isConnected ? Colors.green : Colors.red,
                            ),
                          ],
                        ),
                        selected: isConnected,
                        selectedTileColor: Colors.green.withOpacity(0.1),
                        onTap: () => widget.onDevicePressed(device),
                      ),
                    );
                  },
                );
              }).toList(),
            ],
          ),
      ],
    );
  }

  void _showPriorityDialog(BuildContext context) {
    final manager = context.read<BluetoothPriorityManager>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nuovo gruppo di priorità'),
        content: const Text('Seleziona la priorità per questo dispositivo'),
        actions: [
          TextField(
            decoration: const InputDecoration(labelText: 'Nome Gruppo'),
            onChanged: (value) => setState(() {
              nameGroup = value;
            }),
          ),
          TextButton(
            onPressed: () {
              manager.updatePriorityOrder(devicesGroup, nameGroup);
              manager.refreshAll();
              setState(() {
                priorityGroups = manager.priorityGroups;
                devicesGroup.clear();
                nameGroup = '';
              });
              Navigator.pop(context);
            },
            child: const Text('Crea gruppo'),
          ),
        ],
      ),
    );
  }
}
