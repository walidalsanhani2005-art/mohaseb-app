import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blue,
              child: Icon(Icons.store, color: Colors.white),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daftari ERP', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
                Text('Al-Noor Store', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: 'Search...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Sections', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
              children: const [
                CardBox(title: 'Sales', sub: '142 invoices', icon: Icons.shopping_cart, color: Colors.blue),
                CardBox(title: 'Stock', sub: '324 products', icon: Icons.inventory_2, color: Colors.green),
                CardBox(title: 'Purchases', sub: '86 orders', icon: Icons.shopping_bag, color: Colors.orange),
                CardBox(title: 'Cash', sub: 'Balance 82400', icon: Icons.account_balance_wallet, color: Colors.purple),
                CardBox(title: 'Accounts', sub: '12 clients', icon: Icons.people, color: Colors.teal),
                CardBox(title: 'Reports', sub: 'View all', icon: Icons.bar_chart, color: Colors.red),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Sales', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 6),
                  const Text('248500 SAR', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                  const Text('+12.5% from last week', style: TextStyle(color: Colors.green)),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: const [
                      MyBar(h: 40, day: 'Sat'),
                      MyBar(h: 70, day: 'Sun'),
                      MyBar(h: 55, day: 'Mon'),
                      MyBar(h: 90, day: 'Tue'),
                      MyBar(h: 65, day: 'Wed'),
                      MyBar(h: 110, day: 'Thu'),
                      MyBar(h: 80, day: 'Fri'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(icon: const Icon(Icons.home, color: Colors.blue), onPressed: () {}),
            IconButton(icon: const Icon(Icons.receipt_long, color: Colors.grey), onPressed: () {}),
            const SizedBox(width: 40),
            IconButton(icon: const Icon(Icons.inventory, color: Colors.grey), onPressed: () {}),
            IconButton(icon: const Icon(Icons.person, color: Colors.grey), onPressed: () {}),
          ],
        ),
      ),
    );
  }
}

class CardBox extends StatelessWidget {
  final String title;
  final String sub;
  final IconData icon;
  final Color color;
  const CardBox({super.key, required this.title, required this.sub, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}

class MyBar extends StatelessWidget {
  final double h;
  final String day;
  const MyBar({super.key, required this.h, required this.day});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(width: 28, height: h, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(6))),
        const SizedBox(height: 6),
        Text(day, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}
