import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:qr/qr.dart';

class BluetoothPrinterService {
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? writeCharacteristic;

  // Scan for Bluetooth devices
  Stream<List<ScanResult>> scanForDevices() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
    return FlutterBluePlus.scanResults;
  }

  // Stop scanning
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  // Connect to a Bluetooth device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 15));
      connectedDevice = device;

      // Discover services and find the write characteristic
      List<BluetoothService> services = await device.discoverServices();
      for (BluetoothService service in services) {
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          if (characteristic.properties.write) {
            writeCharacteristic = characteristic;
            return true;
          }
        }
      }
      return false;
    } catch (e) {
      if (kDebugMode) print('Error connecting to device: $e');
      return false;
    }
  }

  // Disconnect from device
  Future<void> disconnect() async {
    if (connectedDevice != null) {
      await connectedDevice!.disconnect();
      connectedDevice = null;
      writeCharacteristic = null;
    }
  }

  // Check if Bluetooth is available and enabled
  Future<bool> isBluetoothAvailable() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (e) {
      return false;
    }
  }

  // Get current Bluetooth state
  Stream<BluetoothAdapterState> getBluetoothState() {
    return FlutterBluePlus.adapterState;
  }

  // Print label with QR code (50mm x 30mm) - Side by side layout
  Future<bool> printLabelWithQR({
    required String barcodeText,
    required String filialName,
    required String productName,
    required String defectDate,
    required String employee,
  }) async {
    if (writeCharacteristic == null) {
      if (kDebugMode) print('No write characteristic found');
      return false;
    }

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = <int>[];

      // Create custom image: QR on left, text on right
      final labelImage = _createCompactLabel(
        barcodeText: barcodeText,
        filialName: filialName,
        productName: productName,
        defectDate: defectDate,
        employee: employee,
      );

      // Print the combined image
      bytes.addAll(generator.imageRaster(labelImage, align: PosAlign.center));

      // Minimal feed and cut
      bytes.addAll(generator.feed(2));
      bytes.addAll(generator.cut());

      // Fast transmission
      const chunkSize = 100;
      for (int i = 0; i < bytes.length; i += chunkSize) {
        int end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        List<int> chunk = bytes.sublist(i, end);
        await writeCharacteristic!.write(chunk, withoutResponse: true);
        await Future.delayed(const Duration(milliseconds: 5));
      }

      return true;
    } catch (e) {
      if (kDebugMode) print('Error printing label: $e');
      return false;
    }
  }

  // Create compact label: QR on left, text on right (optimized for 50x30mm label)
  img.Image _createCompactLabel({
    required String barcodeText,
    required String filialName,
    required String productName,
    required String defectDate,
    required String employee,
  }) {
    // 50mm width = ~384 dots, 30mm height = ~230 dots for 203 DPI printer
    // Using 360x220 for better fit
    const int width = 360;
    const int height = 220;
    const int qrSize = 130;

    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));

    // Generate and draw QR code on left
    final qrCode = QrCode.fromData(
      data: barcodeText,
      errorCorrectLevel: QrErrorCorrectLevel.L,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    final pixelSize = qrSize ~/ moduleCount;

    // Draw QR at position (10, 30) - 20 pixel pastga
    for (int y = 0; y < moduleCount; y++) {
      for (int x = 0; x < moduleCount; x++) {
        if (qrImage.isDark(y, x)) {
          for (int dy = 0; dy < pixelSize; dy++) {
            for (int dx = 0; dx < pixelSize; dx++) {
              final px = 10 + x * pixelSize + dx;
              final py = 30 + y * pixelSize + dy;
              if (px < width && py < height) {
                image.setPixel(px, py, img.ColorRgb8(0, 0, 0));
              }
            }
          }
        }
      }
    }

    // Draw text on right side
    final textX = qrSize + 15;

    // Truncate text if too long to fit in one line
    String truncateText(String text, int maxLength) {
      return text.length > maxLength ? text.substring(0, maxLength) : text;
    }

    // Draw filial name at top right (15 pixel pastga)
    img.drawString(
      image,
      truncateText(filialName, 12),
      font: img.arial24,
      x: textX,
      y: 25,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Draw product name below filial
    img.drawString(
      image,
      truncateText(productName, 12),
      font: img.arial24,
      x: textX,
      y: 55,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Draw defect date
    img.drawString(
      image,
      'Sana: $defectDate',
      font: img.arial24,
      x: textX,
      y: 85,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Draw employee name
    img.drawString(
      image,
      'Xodim: ${truncateText(employee, 10)}',
      font: img.arial24,
      x: textX,
      y: 115,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Draw barcode text (ID) at bottom left - BOLD and LARGER
    final idY = height - 50;
    // Draw text multiple times with slight offset to create bold effect
    for (int dx = 0; dx <= 2; dx++) {
      for (int dy = 0; dy <= 2; dy++) {
        img.drawString(
          image,
          barcodeText,
          font: img.arial24,
          x: 10 + dx,
          y: idY + dy,
          color: img.ColorRgb8(0, 0, 0),
        );
      }
    }

    return image;
  }

}
