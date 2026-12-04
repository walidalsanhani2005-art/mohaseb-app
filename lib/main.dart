import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      home: HomePage(),
    ),
  );
}

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String رسالة = "اضغط اي زر";

  // دالة تتغير لما نضغط زر
  void غير_الرسالة(String اسم_الزر) {
    setState(() {
      رسالة = "انضغط $اسم_الزر";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF1F4F8),
      appBar: AppBar(
        title: Text('دفتري'),
        backgroundColor: Color(0xFFF1F4F8),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(رسالة, style: TextStyle(fontSize: 20)),
            SizedBox(height: 20),
            زرنا(اسم: "زر 1", عند_الضغط: () => غير_الرسالة("زر 1")),
            زرنا(اسم: "زر 2", عند_الضغط: () => غير_الرسالة("زر 2")),
            زرنا(اسم: "زر 3", عند_الضغط: () => غير_الرسالة("زر 3")),
            زرنا(اسم: "زر 4", عند_الضغط: () => غير_الرسالة("زر 4")),
            زرنا(اسم: "زر 5", عند_الضغط: () => غير_الرسالة("زر 5")),
          ],
        ),
      ),
    );
  }
}

// كلاس الزرارت
class زرنا extends StatelessWidget {
  final String اسم;
  final VoidCallback عند_الضغط;

  زرنا({required this.اسم, required this.عند_الضغط});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(
