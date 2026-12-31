import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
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
      floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: Colors.white, foregroundColor: Colors.black),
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
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString('profile_name');
    final savedPhoto = prefs.getString('profile_photo');
    if (!mounted) return;
    setState(() {
      name = savedName;
      photo = savedPhoto;
      loading = false;
    });
  }

  Future<void> saveProfile(String newName, String? newPhoto) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', newName.trim());
    if (newPhoto != null) await prefs.setString('profile_photo', newPhoto);
    if (!mounted) return;
    setState(() {
      name = newName.trim();
      photo = newPhoto ?? photo;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (name == null || name!.isEmpty) {
      return ProfileSetupPage(onSave: saveProfile);
    }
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
    if (picked != null) setState(() => photo = picked.path);
  }

  Future<void> submit() async {
    if (controller.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسمك أولاً')));
      return;
    }
    setState(() => saving = true);
    await widget.onSave(controller.text, photo);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('NEXORA', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
              const SizedBox(height: 12),
              const Text('أهلاً بك! عرّف الآخرين بنفسك', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 28),
              GestureDetector(
                onTap: choosePhoto,
                child: CircleAvatar(
                  radius: 58,
                  backgroundColor: const Color(0xFF292929),
                  backgroundImage: photo == null ? null : FileImage(File(photo!)),
                  child: photo == null ? const Icon(Icons.add_a_photo_outlined, size: 34, color: Colors.white) : null,
                ),
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: choosePhoto, child: const Text('اختيار صورة شخصية')),
              const SizedBox(height: 18),
              TextField(
                controller: controller,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: 'اكتب اسمك',
                  filled: true,
                  fillColor: const Color(0xFF171717),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: saving ? null : submit,
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, padding: const EdgeInsets.all(15)),
                  child: Text(saving ? 'جارٍ الحفظ...' : 'دخول NEXORA'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.name, this.photo});
  final String name;
  final String? photo;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('NEXORA', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2)),
      actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.search)), IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none))],
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF202020), border: Border.all(color: const Color(0xFF444444)), borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            CircleAvatar(radius: 25, backgroundImage: photo == null ? null : FileImage(File(photo!)), child: photo == null ? const Icon(Icons.person) : null),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('مرحباً، $name', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              const Text('أهلاً بك في NEXORA', style: TextStyle(color: Color(0xFFCCCCCC))),
            ])),
          ]),
        ),
        const SizedBox(height: 24),
        const Text('المحادثات', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        const Card(child: ListTile(leading: CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.people, color: Colors.black)), title: Text('المحادثات غير مفعّلة بعد'), subtitle: Text('سيتم تفعيل المحادثات بعد ربط خادم المستخدمين والرسائل.'))),
        const SizedBox(height: 18),
        const Card(child: ListTile(leading: Icon(Icons.groups, color: Colors.white), title: Text('المجموعات'), subtitle: Text('المجموعات ستُضاف في تحديث لاحق.'))),
      ],
    ),
  );
}
