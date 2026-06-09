import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/bluetooth_printer_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bluetooth Printer',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const BluetoothPrinterPage(),
    );
  }
}

class BluetoothPrinterPage extends StatefulWidget {
  const BluetoothPrinterPage({super.key});

  @override
  State<BluetoothPrinterPage> createState() => _BluetoothPrinterPageState();
}

class _BluetoothPrinterPageState extends State<BluetoothPrinterPage> {
  final BluetoothPrinterService _printerService = BluetoothPrinterService();
  List<ScanResult> _scanResults = [];
  bool _isScanning = false;
  bool _isConnected = false;
  String _statusMessage = 'Bluetooth printer topish';

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _printerService.disconnect();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    if (statuses.values.every((status) => status.isGranted)) {
      setState(() {
        _statusMessage = 'Ruxsatlar berildi. Qidirishni boshlang.';
      });
    } else {
      setState(() {
        _statusMessage = 'Bluetooth ruxsatlari kerak!';
      });
    }
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _statusMessage = 'Printerlarni qidiryapman...';
      _scanResults = [];
    });

    _printerService.scanForDevices().listen((results) {
      setState(() {
        _scanResults = results;
      });
    });

    await Future.delayed(const Duration(seconds: 4));
    await _printerService.stopScan();

    setState(() {
      _isScanning = false;
      _statusMessage = '${_scanResults.length} ta qurilma topildi';
    });
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _statusMessage = 'Ulanmoqda...';
    });

    bool connected = await _printerService.connectToDevice(device);

    setState(() {
      _isConnected = connected;
      _statusMessage = connected
          ? 'Ulandi: ${device.platformName}'
          : 'Ulanishda xatolik';
    });
  }

  Future<void> _printLabelWithQR() async {
    if (!_isConnected) {
      _showMessage('Avval printerga ulaning!');
      return;
    }

    setState(() {
      _statusMessage = 'QR kod bilan yorliq chop qilyapman...';
    });

    bool success = await _printerService.printLabelWithQR(
      barcodeText: 'BRS-02022026001',
      filialName: 'Farg\'ona',
      productName: 'Artel televizor',
      defectDate: '02.02.2026',
      employee: 'G\'.Mamurov',
    );

    setState(() {
      _statusMessage = success ? 'Yorliq chop etildi!' : 'Chop etishda xatolik';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluetooth Printer'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status card
            Card(
              color: _isConnected ? Colors.green[50] : Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      _isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
                      size: 48,
                      color: _isConnected ? Colors.green : Colors.blue,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Scan button
            ElevatedButton.icon(
              onPressed: _isScanning ? null : _startScan,
              icon: const Icon(Icons.search),
              label: Text(_isScanning ? 'Qidiryapman...' : 'Printerlarni qidirish'),
            ),
            const SizedBox(height: 16),

            // Device list
            Expanded(
              child: _scanResults.isEmpty
                  ? const Center(
                      child: Text('Printerlar ro\'yxati bo\'sh'),
                    )
                  : ListView.builder(
                      itemCount: _scanResults.length,
                      itemBuilder: (context, index) {
                        final result = _scanResults[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.print),
                            title: Text(
                              result.device.platformName.isEmpty
                                  ? 'Noma\'lum qurilma'
                                  : result.device.platformName,
                            ),
                            subtitle: Text(result.device.remoteId.toString()),
                            trailing: Text('${result.rssi} dBm'),
                            onTap: () => _connectToDevice(result.device),
                          ),
                        );
                      },
                    ),
            ),

            // Print controls (only visible when connected)
            if (_isConnected) ...[
              const Divider(height: 32),
              ElevatedButton.icon(
                onPressed: _printLabelWithQR,
                icon: const Icon(Icons.qr_code),
                label: const Text('QR kod bilan yorliq chop etish'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
