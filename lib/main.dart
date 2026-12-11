import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      home: HomePage(), // أول صفحة تفتح!
    ),
  );
}

// ---------------- الصفحة الرئيسية ----------------
class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('الرئيسية'),
        backgroundColor: Colors.blue,
      ),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            // لما تضغط! روح لصفحة المبيعات!
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SalesPage(),
              ),
            );
          },
          child: Text('المبيعات', style: TextStyle(fontSize: 20)),
        ),
      ),
    );
  }
}

// ---------------- صفحة المبيعات ----------------
class SalesPage extends StatefulWidget {
  @override
  _SalesPageState createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  // حقولك! صح!
  final customerController = TextEditingController(); // اسم العميل!
  final numberController = TextEditingController(); // الكمية / الرقم!
  final itemController = TextEditingController(); // الصنف!
  final searchController = TextEditingController(); // البحث!

  List<Map<String, String>> allSales = [];
  List<Map<String, String>> filteredSales = [];

  @override
  void initState() {
    super.initState();
    filteredSales = allSales;
  }

  void search(String text) {
    setState(() {
      filteredSales = allSales.where((sale) {
        return sale['name']!.contains(text) ||
               sale['item']!.contains(text);
      }).toList();
    });
  }

  void addSale() {
    customerController.clear();
    numberController.clear();
    itemController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('اضافة بيع'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: customerController, decoration: InputDecoration(hintText: 'اسم العميل')),
              SizedBox(height: 10),
              TextField(controller: itemController, decoration: InputDecoration(hintText: 'الصنف')),
              SizedBox(height: 10),
              TextField(controller: numberController, keyboardType: TextInputType.number, decoration: InputDecoration(hintText: 'الكمية')),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                setState(() {
                  allSales.add({
                    'name': customerController.text,
                    'item': itemController.text,
                    'quantity': numberController.text,
                  });
                  filteredSales = allSales;
                });
                Navigator.pop(context);
              },
              child: Text('حفظ'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('المبيعات'), backgroundColor: Colors.blue),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(10),
            child: TextField(
              controller: searchController,
              onChanged: search,
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو الصنف...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          Expanded(
            child: filteredSales.isEmpty
                ? Center(child: Text('ما في ولا بيع! اضغط +'))
                : ListView.builder(
                    itemCount: filteredSales.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        title: Text(filteredSales[index]['name']!),
                        subtitle: Text('الصنف: ${filteredSales[index]['item']!} - الكمية: ${filteredSales[index]['quantity']!}'),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: addSale,
        child: Icon(Icons.add),
      ),
    );
  }
}
