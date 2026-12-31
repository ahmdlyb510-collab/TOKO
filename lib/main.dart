import 'package:flutter/material.dart';

void main() => runApp(const NexoraApp());

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF9B5CFF);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NEXORA',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B10),
        colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF11111A), elevation: 0),
        cardTheme: CardThemeData(color: const Color(0xFF171722), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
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
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.search)), IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF32165B), Color(0xFF171322)]), borderRadius: BorderRadius.circular(22)),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('مرحباً بك في NEXORA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), SizedBox(height: 8), Text('مساحتك للتواصل والمحادثات.')]),
          ),
          const SizedBox(height: 24),
          const Text('المحادثات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Card(child: ListTile(leading: CircleAvatar(backgroundColor: Color(0xFF6D3BAA), child: Icon(Icons.people)), title: Text('سيتم عرض المستخدمين هنا'), subtitle: Text('يلزم ربط خدمة الحسابات والرسائل لتفعيل التواصل المباشر.'))),
          const SizedBox(height: 18),
          const Card(child: ListTile(leading: Icon(Icons.groups, color: Color(0xFFB78AFF)), title: Text('المجموعات'), subtitle: Text('إنشاء المجموعات سيُفعّل بعد إعداد الخادم.'))),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add_comment_outlined)),
    );
  }
}
