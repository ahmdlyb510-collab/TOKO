import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await FirebaseAuth.instance.signInAnonymously();
  runApp(const NexoraApp());
}

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'NEXORA',
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.white, brightness: Brightness.dark),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.black, foregroundColor: Colors.white, elevation: 0),
      cardTheme: CardThemeData(color: const Color(0xFF171717), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    ),
    home: const StartupPage(),
  );
}

class StartupPage extends StatefulWidget {
  const StartupPage({super.key});
  @override
  State<StartupPage> createState() => _StartupPageState();
}
class _StartupPageState extends State<StartupPage> {
  bool loading = true;
  String? name;
  String? photo;
  @override
  void initState() { super.initState(); loadProfile(); }
  Future<void> loadProfile() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() { name = p.getString('profile_name'); photo = p.getString('profile_photo'); loading = false; });
  }
  Future<void> saveProfile(String value, String? image) async {
    final p = await SharedPreferences.getInstance();
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final clean = value.trim();
    await p.setString('profile_name', clean);
    if (image != null) await p.setString('profile_photo', image);
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'uid': uid, 'name': clean, 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (mounted) setState(() { name = clean; photo = image ?? photo; });
  }
  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (name == null || name!.isEmpty) return ProfileSetupPage(onSave: saveProfile);
    return HomePage(name: name!, photo: photo);
  }
}

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key, required this.onSave});
  final Future<void> Function(String, String?) onSave;
  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}
class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final controller = TextEditingController();
  String? photo;
  bool saving = false;
  Future<void> choosePhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null && mounted) setState(() => photo = picked.path);
  }
  Future<void> submit() async {
    if (controller.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسمك أولاً')));
      return;
    }
    setState(() => saving = true);
    try { await widget.onSave(controller.text, photo); }
    catch (_) {
      if (mounted) { setState(() => saving = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الملف الشخصي. تحقق من اتصال الإنترنت.'))); }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Text('NEXORA', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
      const SizedBox(height: 12), const Text('أهلاً بك! عرّف الآخرين بنفسك', style: TextStyle(fontSize: 18)),
      const SizedBox(height: 28),
      GestureDetector(onTap: choosePhoto, child: CircleAvatar(radius: 58, backgroundColor: const Color(0xFF292929),
        backgroundImage: photo == null ? null : FileImage(File(photo!)),
        child: photo == null ? const Icon(Icons.add_a_photo_outlined, size: 34, color: Colors.white) : null)),
      TextButton(onPressed: choosePhoto, child: const Text('اختيار صورة شخصية')),
      const SizedBox(height: 18),
      TextField(controller: controller, textAlign: TextAlign.center, decoration: InputDecoration(
        hintText: 'اكتب اسمك', filled: true, fillColor: const Color(0xFF171717),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: FilledButton(
        onPressed: saving ? null : submit,
        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.all(15)),
        child: Text(saving ? 'جارٍ الحفظ...' : 'دخول NEXORA'))),
    ]),
  ))));
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.name, this.photo});
  final String name;
  final String? photo;
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('NEXORA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2))),
      body: Column(children: [
        ListTile(leading: CircleAvatar(backgroundImage: photo == null ? null : FileImage(File(photo!)), child: photo == null ? const Icon(Icons.person) : null),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('متصل بـ NEXORA')),
        const Divider(color: Color(0xFF333333)),
        const Padding(padding: EdgeInsets.all(16), child: Align(alignment: Alignment.centerRight,
          child: Text('المستخدمون', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)))),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('تعذر تحميل المستخدمين'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final users = snapshot.data!.docs.where((d) => d.id != uid).toList();
            if (users.isEmpty) return const Center(child: Text('لا يوجد مستخدمون آخرون بعد. شارك NEXORA مع شخص آخر ليظهر هنا.'));
            return ListView.builder(itemCount: users.length, itemBuilder: (context, i) {
              final data = users[i].data();
              final otherId = users[i].id;
              return ListTile(leading: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.person, color: Colors.black)),
                title: Text((data['name'] ?? 'مستخدم').toString()),
                subtitle: const Text('اضغط لبدء محادثة'),
                trailing: const Icon(Icons.chat_bubble_outline),
                onTap: () async {
                  final ids = [uid, otherId]..sort();
                  final chatId = ids.join('_');
                  final ref = FirebaseFirestore.instance.collection('chats').doc(chatId);
                  await ref.set({'participants': ids, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
                  if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => ChatPage(chatId: chatId, title: (data['name'] ?? 'محادثة').toString())));
                });
            });
          })),
      ]),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.chatId, required this.title});
  final String chatId;
  final String title;
  @override
  State<ChatPage> createState() => _ChatPageState();
}
class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  bool sending = false;
  Future<void> send() async {
    final value = controller.text.trim();
    if (value.isEmpty || sending) return;
    setState(() => sending = true);
    controller.clear();
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final chat = FirebaseFirestore.instance.collection('chats').doc(widget.chatId);
      await chat.collection('messages').add({'text': value, 'senderId': uid, 'createdAt': FieldValue.serverTimestamp()});
      await chat.set({'lastMessage': value, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم تُرسل الرسالة. حاول مرة أخرى.')));
      controller.text = value;
    } finally { if (mounted) setState(() => sending = false); }
  }
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final messages = FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').orderBy('createdAt');
    return Scaffold(appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: messages.snapshots(), builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('تعذر تحميل الرسائل'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(padding: const EdgeInsets.all(12), children: snapshot.data!.docs.map((doc) {
            final m = doc.data(); final mine = m['senderId'] == uid;
            return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
              constraints: const BoxConstraints(maxWidth: 290), margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: mine ? Colors.white : const Color(0xFF252525), borderRadius: BorderRadius.circular(16)),
              child: Text((m['text'] ?? '').toString(), style: TextStyle(color: mine ? Colors.black : Colors.white))));
          }).toList());
        })),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
          Expanded(child: TextField(controller: controller, minLines: 1, maxLines: 4, decoration: InputDecoration(
            hintText: 'اكتب رسالة...', filled: true, fillColor: const Color(0xFF1B1B1B),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none)))),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: sending ? null : send, icon: const Icon(Icons.send), style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black)),
        ]))),
      ]));
  }
}
