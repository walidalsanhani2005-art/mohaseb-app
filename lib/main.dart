import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BuyScreen(),
    );
  }
}

class BuyScreen extends StatefulWidget {
  @override
  _BuyScreenState createState() => _BuyScreenState();
}

class _BuyScreenState extends State<BuyScreen> {
  TextEditingController supplier = TextEditingController();
  TextEditingController invoiceNo = TextEditingController(text: '3');
  TextEditingController notes = TextEditingController();
  TextEditingController itemName = TextEditingController();
  TextEditingController qty = TextEditingController();
  TextEditingController price = TextEditingController();

  List<Map<String, String>> table = [];

  double totalAll() {
    double sum = 0;
    for (var item in table) {
      sum += double.parse(item['total']!);
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('شراء آجل'), centerTitle: true),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: supplier,
              decoration: InputDecoration(labelText: 'المورد', border: OutlineInputBorder()),
            ),
            SizedBox(height: 10),
            TextField(
              controller: invoiceNo,
              decoration: InputDecoration(labelText: 'رقم', border: OutlineInputBorder()),
            ),
            SizedBox(height: 10),
            TextField(
              controller: notes,
              decoration: InputDecoration(labelText: 'ملاحظات', border: OutlineInputBorder()),
            ),
            SizedBox(height: 20),
            TextField(
              controller: itemName,
              decoration: InputDecoration(labelText: 'اكتب اسم الصنف', border: OutlineInputBorder()),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qty,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'الكمية', border: OutlineInputBorder()),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'السعر', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (itemName.text.isEmpty || qty.text.isEmpty || price.text.isEmpty) return;
                  setState(() {
                    double k = double.parse(qty.text);
                    double s = double.parse(price.text);
                    double total = k * s;
                    table.add({
                      'name': itemName.text,
                      'qty': qty.text,
                      'price': price.text,
                      'total': total.toString(),
                    });
                    itemName.clear();
                    qty.clear();
                    price.clear();
                  });
                },
                child: Text('اضافة للجدول'),
              ),
            ),
            SizedBox(height: 20),
            Container(
              color: Colors.grey[300],
              padding: EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('الصنف', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('السعر', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('الاجمالي', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Column(
              children: table.map((item) {
                return Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(item['name']!),
                      Text(item['qty']!),
                      Text(item['price']!),
                      Text(item['total']!),
                    ],
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 20),
            Text('الاجمالي الكلي: ${totalAll()}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
