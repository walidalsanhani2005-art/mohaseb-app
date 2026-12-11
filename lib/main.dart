import 'package:flutter/material.dart';

void main() {
  runApp(MaterialApp(home: HomePage()));
}

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('نظام محاسبي متكامل')),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            // ✅ هنا نطلع نافذة نص صفحة، مو صفحة كاملة!
            showDialog(
              context: context,
              builder: (context) => SalesDialog(),
            );
          },
          child: Text('المبيعات'),
        ),
      ),
    );
  }
}

// ✅ النافذة - نص صفحة!
class SalesDialog extends StatefulWidget {
  @override
  State<SalesDialog> createState() => _SalesDialogState();
}

class _SalesDialogState extends State<SalesDialog> {
  bool closeAfterSave = true;
  String type = 'صرف';
  String accountType = 'دائن';

  TextEditingController customerController = TextEditingController();
  TextEditingController itemController = TextEditingController();
  TextEditingController quantityController = TextEditingController();
  TextEditingController amountController = TextEditingController();
  TextEditingController detailsController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Checkbox(
            value: closeAfterSave,
            onChanged: (v) => setState(() => closeAfterSave = v!),
          ),
          Expanded(
            child: Text(
              'اضافة سند صرف/قبض',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min, // ✅ مهم! خليها نص صفحة بس!
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(8),
              color: Colors.blue[100],
              child: Text('3:33 11/12/2026 الجمعة', textAlign: TextAlign.center),
            ),
            SizedBox(height: 10),

            TextField(
              controller: customerController,
              decoration: InputDecoration(
                labelText: 'اسم العميل',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            SizedBox(height: 8),

            TextField(
              controller: itemController,
              decoration: InputDecoration(
                labelText: 'اسم الصنف',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'الكمية',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'المبلغ',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            Row(
              children: [
                Expanded(child: Text('النوع', textAlign: TextAlign.center)),
                Expanded(
                  child: DropdownButton<String>(
                    value: accountType,
                    isExpanded: true,
                    items: ['دائن', 'مدين']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setState(() => accountType = v!),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            TextField(
              controller: detailsController,
              decoration: InputDecoration(
                labelText: 'التفاصيل',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.camera_alt),
              ),
            ),
            SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Radio<String>(
                  value: 'صرف',
                  groupValue: type,
                  onChanged: (v) => setState(() => type = v!),
                ),
                Text('صرف'),
                Radio<String>(
                  value: 'قبض',
                  groupValue: type,
                  onChanged: (v) => setState(() => type = v!),
                ),
                Text('قبض'),
              ],
            ),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          onPressed: () {},
          child: Text('حفظ'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          onPressed: () {},
          child: Text('ارسال'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800]),
          onPressed: () {},
          child: Text('صوره'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.pink),
          onPressed: () => Navigator.pop(context), // ✅ اغلاق النافذة
          child: Text('اغلاق'),
        ),
      ],
    );
  }
}
