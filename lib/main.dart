import 'package:flutter/material.dart';

void main() => runApp(const NexoraApp());

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFFFFFFF);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEXORA',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: ColorScheme.fromSeed(seedColor: white, brightness: Brightness.dark),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF000000), foregroundColor: white, elevation: 0),
        cardTheme: CardThemeData(
          color: const Color(0xFF171717),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: white,
          foregroundColor: Color(0xFF000000),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NEXORA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.search)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF202020),
              border: Border.all(color: const Color(0xFF444444)),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مرحباً بك في NEXORA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                SizedBox(height: 8),
                Text('مساحتك للتواصل والمحادثات.', style: TextStyle(color: Color(0xFFCCCCCC))),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('المحادثات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 10),
          const Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.people, color: Colors.black)),
              title: Text('سيتم عرض المستخدمين هنا', style: TextStyle(color: Colors.white)),
              subtitle: Text('يلزم ربط خدمة الحسابات والرسائل لتفعيل التواصل المباشر.', style: TextStyle(color: Color(0xFFBBBBBB))),
            ),
          ),
          const SizedBox(height: 18),
          const Card(
            child: ListTile(
              leading: Icon(Icons.groups, color: Colors.white),
              title: Text('المجموعات', style: TextStyle(color: Colors.white)),
              subtitle: Text('إنشاء المجموعات سيُفعّل بعد إعداد الخادم.', style: TextStyle(color: Color(0xFFBBBBBB))),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add_comment_outlined)),
    );
  }
}
