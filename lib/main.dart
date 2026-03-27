import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_thermal_printer/flutter_thermal_printer.dart';
import 'package:flutter_thermal_printer/utils/printer.dart';

void main() {
  runApp(
    const MaterialApp(debugShowCheckedModeBanner: false, home: EpsonOTGApp()),
  );
}

class EpsonOTGApp extends StatefulWidget {
  const EpsonOTGApp({super.key});

  @override
  State<EpsonOTGApp> createState() => _EpsonOTGAppState();
}

class _EpsonOTGAppState extends State<EpsonOTGApp> {
  // 1. Create the plugin instance
  final _printerPlugin = FlutterThermalPrinter.instance;

  // List to store discovered USB devices
  List<Printer> _printers = [];
  StreamSubscription<List<Printer>>? _subscription;

  @override
  void initState() {
    super.initState();
    _initScanner();
  }

  // 2. Setup the "listener" for the OTG cable
  void _initScanner() {
    _subscription = _printerPlugin.devicesStream.listen((event) {
      setState(() {
        _printers = event;
      });
    });
  }

  // 3. Scan specifically for USB/OTG
  void _startScan() async {
    // This tells Android to look for the Epson via the cable
    await _printerPlugin.getPrinters(connectionTypes: [ConnectionType.USB]);
  }

  // 4. Print using the "Widget" method (Best for POS)
  Future<void> _handlePrint(Printer printer) async {
    // First, ensure we are connected
    if (!(printer.isConnected ?? false)) {
      await _printerPlugin.connect(printer);
    }

    // Check if the widget is still in the tree
    if (!mounted) return;

    // Send the receipt widget to the printer

    await _printerPlugin.printWidget(
      context,
      printer: printer,
      // width: 550, // Standard for 80mm Epson paper
      cutAfterPrinted: true,
      widget: receiptWidget(printer.connectionTypeString), //_buildReceipt(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Epson POS - OTG Mode"),
        backgroundColor: Colors.blueGrey,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text("Ensure OTG adapter is connected to your A52s"),
          ),
          ElevatedButton.icon(
            onPressed: _startScan,
            icon: const Icon(Icons.search),
            label: const Text("Scan for Printer"),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: _printers.length,
              itemBuilder: (context, index) {
                final p = _printers[index];
                return ListTile(
                  leading: const Icon(Icons.usb),
                  title: Text(p.name ?? "Epson Printer"),
                  subtitle: Text(
                    "Status: ${p.isConnected! ? "Connected" : "Disconnected"}",
                  ),
                  trailing: ElevatedButton(
                    onPressed: () => _handlePrint(p),
                    child: const Text("Print Receipt"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 5. The Receipt Design (Localized for Jamaica)
  Widget _buildReceipt() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "MY POS SYSTEM",
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const Text("Kingston, Jamaica"),
          const SizedBox(height: 10),
          const Divider(color: Colors.black, thickness: 2),
          _itemRow("Beef Patty", "J\$250.00"),
          _itemRow("Coco Bread", "J\$100.00"),
          _itemRow("Big Foot", "J\$80.00"),
          const Divider(color: Colors.black),
          _itemRow("TOTAL", "J\$430.00", isBold: true),
          const SizedBox(height: 30),
          const Text(
            "Thank You!",
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Future<List<int>> _generateReceipt({String? type}) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    List<int> bytes = [];
    bytes += generator.text(
      'FLUTTER THERMAL PRINTER',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'Item', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'Price',
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'Apple', width: 6),
      PosColumn(
        text: '\$1.00',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Banana', width: 6),
      PosColumn(
        text: '\$0.50',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);
    bytes += generator.row([
      PosColumn(text: 'Orange', width: 6),
      PosColumn(
        text: '\$0.75',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);
    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: 'Total', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: '\$2.25',
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);
    bytes += generator.feed(1);
    bytes += generator.text(
      'Printer Type: ${type ?? "Unknown"}',
      styles: const PosStyles(align: PosAlign.left),
    );
    bytes += generator.feed(2);
    bytes += generator.text(
      'Thank you for your purchase!',
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.cut();
    return bytes;
  }

  @override
  void dispose() {
    _subscription?.cancel(); // Stop listening when app closes
    super.dispose();
  }
}

Widget receiptWidget(String printerType) {
  log("Date1: ${DateTime.now()}");
  final widget = SizedBox(
    width: 300,
    child: Material(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                'FLUTTER THERMAL PRINTER',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(thickness: 2),
            const SizedBox(height: 10),
            _buildReceiptRow('Item', 'Price'),
            const Divider(),
            _buildReceiptRow('Apple', '\$1.00'),
            _buildReceiptRow('Banana', '\$0.50'),
            _buildReceiptRow('Orange', '\$0.75'),
            const Divider(thickness: 2),
            _buildReceiptRow('Total', '\$2.25', isBold: true),
            const SizedBox(height: 20),
            _buildReceiptRow('Printer Type', printerType),
            const SizedBox(height: 50),
            const Center(
              child: Text(
                'Thank you for your purchase!',
                style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
              ),
            ),
            _itemRow("TOTAL", "J\$430.00", isBold: true),
            const SizedBox(height: 30),
          ],
        ),
      ),
    ),
  );

  log("Date1: ${DateTime.now()}");
  return widget;
}

Widget _buildReceiptRow(
  String leftText,
  String rightText, {
  bool isBold = false,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          leftText,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          rightText,
          style: TextStyle(
            fontSize: 16,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    ),
  );
}

Widget _itemRow(String label, String price, {bool isBold = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          price,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    ),
  );
}
