import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:image/image.dart' as img;
import 'package:qr/qr.dart';

class BluetoothPrinterService {
  BluetoothDevice? connectedDevice;
  BluetoothCharacteristic? writeCharacteristic;

  // Bluetooth printerlarni qidirish
  Stream<List<ScanResult>> scanForDevices() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));

    // Faqat printer qurilmalarni filtrlash
    return FlutterBluePlus.scanResults.map((results) {
      return results.where((result) {
        final name = result.device.platformName.toLowerCase();
        // Printer nomlarida odatda "print", "printer", "pos" so'zlari bo'ladi
        return name.contains('print') ||
            name.contains('pos') ||
            name.contains('thermal') ||
            name.contains('bluetooth printer') ||
            name.contains('rpp') ||
            name.contains('mpt') ||
            name.contains('58mm') ||
            name.contains('617');
      }).toList();
    });
  }

  // Qidirishni to'xtatish
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  // Bluetooth qurilmaga ulanish
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 15));
      connectedDevice = device;

      // Servislarni topish va yozish xususiyatini aniqlash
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
      if (kDebugMode) print('Qurilmaga ulanishda xatolik: $e');
      return false;
    }
  }

  // Qurilmadan uzilish
  Future<void> disconnect() async {
    if (connectedDevice != null) {
      await connectedDevice!.disconnect();
      connectedDevice = null;
      writeCharacteristic = null;
    }
  }

  // Bluetooth mavjudligini tekshirish
  Future<bool> isBluetoothAvailable() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (e) {
      return false;
    }
  }

  // Bluetooth holatini olish
  Stream<BluetoothAdapterState> getBluetoothState() {
    return FlutterBluePlus.adapterState;
  }

  // QR kod bilan etiketka chop etish (50mm x 30mm)
  Future<bool> printLabelWithQR({
    required String barcodeText,
    required String filialName,
    required String productName,
    required String defectDate,
  }) async {
    if (writeCharacteristic == null) {
      if (kDebugMode) print('No write characteristic found');
      return false;
    }

    try {
      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = <int>[];

      // Maxsus rasm yaratish: chap tomonda QR, o'ng tomonda matn
      final labelImage = _createCompactLabel(
        barcodeText: barcodeText,
        filialName: filialName,
        productName: productName,
        defectDate: defectDate,
      );

      // Rasmni chop etish
      bytes.addAll(generator.imageRaster(labelImage, align: PosAlign.left));

      // Etiketkalar orasidagi bo'sh joyni hisobga olish
      // 50x30mm etiketka uchun: 30mm chop etildi + ~3mm gap = ~33mm
      // Qo'shimcha 3-4 qator feed qilish kerak (har qator ~3.75mm)
      bytes.addAll(generator.feed(8));

      // Cut buyrug'i (agar printer qo'llab-quvvatlasa)
      bytes.addAll(generator.emptyLines(4));
      bytes.addAll(generator.cut());

      // Tez uzatish
      const chunkSize = 100;
      for (int i = 0; i < bytes.length; i += chunkSize) {
        int end = (i + chunkSize < bytes.length) ? i + chunkSize : bytes.length;
        List<int> chunk = bytes.sublist(i, end);
        await writeCharacteristic!.write(chunk, withoutResponse: true);
        await Future.delayed(const Duration(milliseconds: 5));
      }

      return true;
    } catch (e) {
      if (kDebugMode) print('Etiketka chop etishda xatolik: $e');
      return false;
    }
  }

  // Ixcham etiketka yaratish: chap tomonda QR, o'ng tomonda matn (50x30mm uchun)
  img.Image _createCompactLabel({
    required String barcodeText,
    required String filialName,
    required String productName,
    required String defectDate,
  }) {
    // 50mm kenglik = ~384 nuqta, 30mm balandlik = ~230 nuqta (203 DPI printer uchun)
    // Yaxshi joylashish uchun 360x220 ishlatiladi
    const int width = 360;
    const int height = 220;
    const int qrSize = 110;

    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));

    // Chap tomonda QR kod yaratish va chizish
    final qrCode = QrCode.fromData(data: barcodeText, errorCorrectLevel: QrErrorCorrectLevel.L);
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    final pixelSize = qrSize ~/ moduleCount;

    // QR kodni (10, 30) pozitsiyada chizish - 20 piksel pastga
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

    // O'ng tomonda matnlarni chizish
    final textX = qrSize + 25;

    // Matn juda uzun bo'lsa qisqartirish
    String truncateText(String text, int maxLength) {
      return text.length > maxLength ? text.substring(0, maxLength) : text;
    }

    // Yuqori o'ng tomonda filial nomini chizish
    img.drawString(image, truncateText(filialName, 12), font: img.arial24, x: textX, y: 25, color: img.ColorRgb8(0, 0, 0));

    // Filial ostida tovar nomini 2 qatorda chizish
    // Tovar nomini 2 qismga bo'lish (har qator 20 belgidan ko'p bo'lmaydi)
    String productLine1 = productName.length <= 20 ? productName : productName.substring(0, 20);
    String productLine2 = productName.length > 20 ? productName.substring(20, productName.length > 40 ? 40 : productName.length) : '';

    img.drawString(image, productLine1, font: img.arial24, x: textX, y: 55, color: img.ColorRgb8(0, 0, 0));

    // Agar tovar nomi 2 qator bo'lsa, ikkinchi qatorni chizish
    if (productLine2.isNotEmpty) {
      img.drawString(image, productLine2, font: img.arial24, x: textX, y: 80, color: img.ColorRgb8(0, 0, 0));
    }

    // Sanani chizish (har doim bir xil masofada - 1 yoki 2 qator bo'lishidan qat'i nazar)
    img.drawString(image, 'Sana: $defectDate', font: img.arial24, x: textX, y: 110, color: img.ColorRgb8(0, 0, 0));

    // Pastda chap tomonda tovar ID ni qalin va katta chizish
    final idY = height - 50;
    // Qalin effekt uchun matnni bir necha marta chizish
    for (int dx = 0; dx <= 0; dx++) {
      for (int dy = 0; dy <= 0; dy++) {
        img.drawString(image, barcodeText, font: img.arial24, x: 10 + dx, y: idY + dy, color: img.ColorRgb8(0, 0, 0));
      }
    }

    return image;
  }
}
