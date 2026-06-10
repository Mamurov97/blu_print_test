# Bluetooth Printer - QR Label Chop Etish Loyihasi

## Loyiha Haqida

Bu Flutter ilovasi Bluetooth thermal printer orqali QR kod va ma'lumotlarni o'z ichiga olgan etiketkalarni chop etish uchun mo'ljallangan. Loyiha 50mm x 30mm o'lchamdagi yopishtiriladigan etiketkalar uchun optimallashtirilgan.

## Texnologiyalar

### Asosiy Paketlar

1. **flutter_blue_plus** (v1.32.12)
   - Bluetooth Low Energy (BLE) qurilmalar bilan ishlash
   - Printer qidirish va ulanish

2. **esc_pos_utils_plus** (v2.0.1+6)
   - ESC/POS buyruqlarini yaratish
   - Thermal printer bilan aloqa

3. **qr** (v3.0.1)
   - QR kod generatsiya qilish
   - Error correction qo'llab-quvvatlash

4. **image** (v4.0.17)
   - Rasm yaratish va manipulatsiya
   - QR kod va matnlarni rasmga aylantirish

5. **permission_handler** (v11.3.1)
   - Bluetooth va location ruxsatlarini so'rash

## Loyiha Tuzilmasi

```
lib/
├── main.dart                           # UI va asosiy mantiq
└── services/
    └── bluetooth_printer_service.dart  # Bluetooth printer xizmati
```

## Fayl Tavsifi

### 1. main.dart

**Maqsad:** Foydalanuvchi interfeysi va asosiy dastur mantiq

**Asosiy Komponentlar:**

- **MyApp:** Root widget, Material design sozlamalari
- **BluetoothPrinterPage:** Stateful widget, asosiy sahifa
- **_BluetoothPrinterPageState:** State management

**Asosiy Funksiyalar:**

```dart
_checkPermissions()      // Bluetooth ruxsatlarini tekshirish
_startScan()            // Printerlarni qidirish
_connectToDevice()      // Printerga ulanish
_printLabelWithQR()     // Etiketka chop etish
```

**UI Elementlari:**

1. **Status Card:** Ulanish holatini ko'rsatish
2. **Qidirish Tugmasi:** Printerlarni qidirish
3. **Qurilmalar Ro'yxati:** Topilgan printerlar
4. **Chop Etish Tugmasi:** QR label chop etish (ulanganida ko'rinadi)

### 2. bluetooth_printer_service.dart

**Maqsad:** Bluetooth printer bilan ishlash uchun barcha funksiyalar

**Asosiy O'zgaruvchilar:**

```dart
BluetoothDevice? connectedDevice           // Ulangan qurilma
BluetoothCharacteristic? writeCharacteristic  // Yozish xususiyati
```

**Asosiy Metodlar:**

#### 1. scanForDevices()
```dart
Stream<List<ScanResult>> scanForDevices()
```
- Bluetooth printerlarni qidiradi
- Faqat printer nomlarini filtrlaydi (print, pos, thermal, 617, va h.k.)
- Stream qaytaradi

#### 2. connectToDevice()
```dart
Future<bool> connectToDevice(BluetoothDevice device)
```
- Tanlangan printerga ulanadi
- Write characteristic topadi
- Success/failure qaytaradi

#### 3. printLabelWithQR()
```dart
Future<bool> printLabelWithQR({
  required String barcodeText,   // Tovar ID
  required String filialName,    // Filial nomi
  required String productName,   // Tovar nomi (2 qator bo'lishi mumkin)
  required String defectDate,    // Yaratilgan sana
})
```

**Qanday Ishlaydi:**

1. ESC/POS generator yaratadi (58mm qog'oz uchun)
2. `_createCompactLabel()` metodidan maxsus rasm yaratadi
3. Rasmni ESC/POS formatiga o'giradi
4. 100 baytlik qismlarga bo'lib, printerga yuboradi
5. Etiketkalar orasidagi bo'shliqni hisobga oladi (feed 8 qator)
6. Cut buyrug'ini yuboradi

#### 4. _createCompactLabel()
```dart
img.Image _createCompactLabel({...})
```

**Rasm Parametrlari:**
- Kenglik: 360 piksel (50mm uchun)
- Balandlik: 220 piksel (30mm uchun)
- QR kod: 110x110 piksel

**Layout:**

```
┌──────────────────────────────────────┐
│                                      │
│  QR CODE     Filial nomi             │
│  (110x110)                           │
│              Tovar nomi (1-qator)    │
│              Tovar nomi (2-qator)*   │
│                                      │
│              Sana: 02.02.2026        │
│                                      │
│  TOVAR ID (qalin, katta)             │
│                                      │
└──────────────────────────────────────┘
* Agar tovar nomi 20 belgidan uzun bo'lsa
```

**Matn Joylashishi:**
- Filial: y=25, arial24
- Tovar (1-qator): y=55, arial24
- Tovar (2-qator): y=80, arial24 (agar kerak bo'lsa)
- Sana: y=110, arial24 (har doim bir joyda)
- ID: y=170 (pastda), arial24, qalin (2x2 grid)

**QR Kod Parametrlari:**
- Pozitsiya: (10, 30)
- O'lcham: 110x110 piksel
- Error correction: Low (tezroq)

## Ishlash Jarayoni

### 1. Dasturni Ishga Tushirish

```bash
flutter run
```

### 2. Foydalanuvchi Amal Qilish Tartibi

1. **Ruxsatlar:** Dastur avtomatik Bluetooth va Location ruxsatlarini so'raydi
2. **Qidirish:** "Printerlarni qidirish" tugmasini bosing
3. **Ulanish:** Ro'yxatdan printerni tanlang
4. **Chop Etish:** "QR kod bilan yorliq chop etish" tugmasini bosing

### 3. Chop Etish Jarayoni

```
Foydalanuvchi tugmani bosadi
    ↓
printLabelWithQR() chaqiriladi
    ↓
_createCompactLabel() rasm yaratadi
    ↓
Generator ESC/POS buyruqlarini yaratadi
    ↓
Ma'lumot 100 baytlik qismlarga bo'linadi
    ↓
Har bir qism printerga yuboriladi (5ms interval)
    ↓
Feed va Cut buyruqlari yuboriladi
    ↓
Etiketka chiqadi
```

## Muhim Sozlamalar

### Printer Parametrlari

```dart
PaperSize.mm58           // 58mm qog'oz kengligi
chunkSize: 100           // 100 bayt/qism (tez uzatish)
withoutResponse: true    // Response kutmasdan yuborish
delay: 5ms               // Qismlar orasidagi interval
feed: 8                  // Etiketkalar orasidagi bo'shliq (30mm)
```

### Etiketka O'lchamlari

```dart
width: 360 piksel        // 50mm ≈ 384 dots (203 DPI)
height: 220 piksel       // 30mm ≈ 230 dots (203 DPI)
qrSize: 110 piksel       // QR kod o'lchami
```

### Matn Kesish

```dart
filialName: 12 belgi maksimum
productName: 20 belgi/qator (2 qatorgacha, jami 40 belgi)
```

## Xatoliklarni Bartaraf Qilish

### Umumiy Xatoliklar

1. **"No write characteristic found"**
   - Sabab: Printer ESC/POS protokolini qo'llab-quvvatlamaydi
   - Yechim: Boshqa printerni sinab ko'ring

2. **"Qurilmaga ulanishda xatolik"**
   - Sabab: Bluetooth o'chirilgan yoki ruxsat berilmagan
   - Yechim: Bluetooth va ruxsatlarni tekshiring

3. **Etiketka to'g'ri kesilmaydi**
   - Sabab: `feed()` qiymati noto'g'ri
   - Yechim: `feed(8)` ni 6-10 oralig'ida sozlang

4. **Matn ko'rinmaydi**
   - Sabab: Shrift rangi yoki pozitsiya xato
   - Yechim: `ColorRgb8(0, 0, 0)` va pozitsiyalarni tekshiring

## Service Faylni Boshqa Loyihada Ishlatish

### 1. Service Faylni Nusxalash

```bash
# bluetooth_printer_service.dart ni yangi loyihaga nusxalang
cp lib/services/bluetooth_printer_service.dart [yangi_loyiha]/lib/services/
```

### 2. Paketlarni O'rnatish

`pubspec.yaml` ga qo'shing:

```yaml
dependencies:
  flutter_blue_plus: ^1.32.12
  esc_pos_utils_plus: ^2.0.1+6
  qr: ^3.0.1
  image: ^4.0.17
  permission_handler: ^11.3.1
```

### 3. Ruxsatlarni Sozlash

**Android** (`android/app/src/main/AndroidManifest.xml`):
```xml
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

**iOS** (`ios/Runner/Info.plist`):
```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Printerga ulanish uchun Bluetooth kerak</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Bluetooth qurilmalarni qidirish uchun</string>
```

### 4. Service Ishlatish

```dart
import 'services/bluetooth_printer_service.dart';

class MyPage extends StatefulWidget {
  @override
  State<MyPage> createState() => _MyPageState();
}

class _MyPageState extends State<MyPage> {
  final BluetoothPrinterService _printerService = BluetoothPrinterService();

  // Printerlarni qidirish
  void _scanPrinters() {
    _printerService.scanForDevices().listen((results) {
      // results - topilgan printerlar ro'yxati
      for (var result in results) {
        print('Printer: ${result.device.platformName}');
      }
    });
  }

  // Printerga ulanish
  Future<void> _connect(BluetoothDevice device) async {
    bool connected = await _printerService.connectToDevice(device);
    if (connected) {
      print('Ulandi!');
    }
  }

  // Etiketka chop etish
  Future<void> _print() async {
    bool success = await _printerService.printLabelWithQR(
      barcodeText: 'MAHSULOT-001',
      filialName: 'Toshkent',
      productName: 'Samsung Galaxy S24',
      defectDate: '10.06.2026',
    );

    if (success) {
      print('Chop etildi!');
    }
  }
}
```

## Optimallashtirishlar

### Tezlik

- `withoutResponse: true` - Tezroq yuborish
- `chunkSize: 100` - Katta qismlar
- `delay: 5ms` - Minimal kutish
- Error correction: Low - Tezroq QR generatsiya

### Sifat

- QR kod: 110x110 piksel - Skanerlash uchun yetarli
- Font: arial24 - O'qish uchun yaxshi
- Bold effect: 2x2 grid - Tovar ID uchun

### Qog'oz Tejash

- `feed(8)` - Minimal bo'shliq
- Compact layout - 220 piksel balandlik
- 2 qatorli tovar nomi - Ko'proq ma'lumot

## Kelajakda Qo'shish Mumkin

1. **Bir nechta etiketka chop etish** - Loop bilan
2. **Barcode (1D)** - QR kod o'rniga
3. **Turli o'lchamlar** - 40x30mm, 50x40mm
4. **Shablon saqlash** - SQLite yoki shared_preferences
5. **Logo qo'shish** - Kompaniya logotipi
6. **Printer sozlamalari** - Contrast, speed, va h.k.

## Muallif

Loyiha test maqsadida yaratilgan.

## Litsenziya

MIT License - Erkin foydalanish mumkin.
