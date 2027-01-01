import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

final db=FirebaseFirestore.instance, auth=FirebaseAuth.instance;
final store=FirebaseStorage.instance;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? startupError;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    startupError = e.toString();
  }
  runApp(App(startupError: startupError));
}

class App extends StatelessWidget {
  const App({super.key, this.startupError});
  final String? startupError;
  @override
  Widget build(BuildContext c) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'TOKO',
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.white, brightness: Brightness.dark),
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(backgroundColor: Colors.black),
    ),
    home: startupError == null ? const AuthGate() : StartupError(message: startupError!),
  );
}

class StartupError extends StatefulWidget {
  const StartupError({super.key, required this.message});
  final String message;
  @override
  State<StartupError> createState() => _StartupErrorState();
}
class _StartupErrorState extends State<StartupError> {
  bool busy = false;
  String? error;
  Future<void> retry() async {
    setState(() { busy = true; error = null; });
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      runApp(const App());
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); busy = false; });
    }
  }
  @override
  Widget build(BuildContext c) => Scaffold(
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off, size: 52),
        const SizedBox(height: 16),
        const Text('تعذر الاتصال بخدمات TOKO', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Text(error ?? widget.message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 18),
        FilledButton(onPressed: busy ? null : retry, child: Text(busy ? 'جارٍ المحاولة...' : 'إعادة المحاولة')),
      ]),
    )),
  );
}


class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: auth.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snapshot.data == null ? const GoogleLogin() : const Start();
    },
  );
}

class GoogleLogin extends StatefulWidget {
  const GoogleLogin({super.key});
  @override
  State<GoogleLogin> createState() => _GoogleLoginState();
}

class _GoogleLoginState extends State<GoogleLogin> {
  bool busy = false;
  String? error;
  Future<void> signIn() async {
    setState(() { busy = true; error = null; });
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) {
        if (mounted) setState(() => busy = false);
        return;
      }
      final tokens = await account.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: tokens.accessToken,
        idToken: tokens.idToken,
      );
      final current = auth.currentUser;
      if (current != null && current.isAnonymous) {
        await current.linkWithCredential(credential);
      } else {
        await auth.signInWithCredential(credential);
      }
      if (mounted) setState(() => busy = false);
    } catch (e) {
      if (mounted) setState(() {
        error = 'تعذر تسجيل الدخول بجوجل. تأكد من إعداد Firebase ثم حاول مرة أخرى.';
        busy = false;
      });
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('TOKO', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 2)),
        const SizedBox(height: 12),
        const Text('سجّل الدخول للمتابعة'),
        const SizedBox(height: 22),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: busy ? null : signIn,
          icon: const Icon(Icons.login),
          label: Text(busy ? 'جارٍ تسجيل الدخول...' : 'تسجيل الدخول باستخدام Google'),
        )),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, textAlign: TextAlign.center),
        ],
      ]),
    )),
  );
}

class Start extends StatefulWidget { const Start({super.key}); @override State<Start> createState()=>_StartState(); }
class _StartState extends State<Start>{
  Map<String,dynamic>? p;
  bool busy=true;
  String? error;
  Future<void> load() async {
    setState(() { busy = true; error = null; });
    try {
      final user = auth.currentUser;
      if (user == null) throw Exception('لم يتم تسجيل الدخول إلى Firebase');
      final d = await db.collection('users').doc(user.uid).get();
      if (mounted) setState(() { p = d.data(); busy = false; });
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); busy = false; });
    }
  }
  @override void initState(){super.initState();load();}
  @override Widget build(BuildContext c) => busy
    ? const Scaffold(body: Center(child: CircularProgressIndicator()))
    : error != null
      ? Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off, size: 48),
          const SizedBox(height: 12),
          const Text('تعذر تحميل حسابك', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: load, child: const Text('إعادة المحاولة')),
        ]))))
      : (p == null || p!['username'] == null
          ? ProfileEditor(initial:p,onDone:load,first:true)
          : Home(profile:p!));
}

class ProfileEditor extends StatefulWidget { const ProfileEditor({super.key,this.initial,required this.onDone,this.first=false}); final Map<String,dynamic>? initial; final Future<void> Function() onDone; final bool first; @override State<ProfileEditor> createState()=>_ProfileEditorState(); }
class _ProfileEditorState extends State<ProfileEditor>{ late final n=TextEditingController(text:widget.initial?['name']??''); late final u=TextEditingController(text:widget.initial?['username']??''); String? photo; XFile? picked; bool busy=false; @override void initState(){super.initState();photo=widget.initial?['photoUrl'];}
Future<void> choose()async{final x=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:45,maxWidth:256,maxHeight:256);if(x!=null)setState(()=>picked=x);}
Future<void> save()async{final name=n.text.trim(), user=u.text.trim().toLowerCase();if(name.isEmpty||!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(user)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Username من 3 إلى 20 حرفاً إنجليزياً أو رقماً أو _')));return;}setState(()=>busy=true);try{final uid=auth.currentUser!.uid;String? url=photo;if(picked!=null){final bytes=await File(picked!.path).readAsBytes();if(bytes.length>700000)throw Exception('الصورة كبيرة؛ اختر صورة أصغر');url='data:image/jpeg;base64,${base64Encode(bytes)}';}await db.runTransaction((t)async{final nr=db.collection('usernames').doc(user);final nd=await t.get(nr);if(nd.exists&&nd.data()?['uid']!=uid)throw Exception('TAKEN');final old=widget.initial?['username'];if(old!=null&&old!=user){final or=db.collection('usernames').doc(old);final od=await t.get(or);if(od.exists&&od.data()?['uid']==uid)t.delete(or);}t.set(nr,{'uid':uid,'username':user});t.set(db.collection('users').doc(uid),{'uid':uid,'name':name,'username':user,'photoUrl':url,'updatedAt':FieldValue.serverTimestamp(),if(widget.initial?['createdAt']==null)'createdAt':FieldValue.serverTimestamp()},SetOptions(merge:true));});await widget.onDone();if(mounted&&!widget.first)Navigator.pop(context);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().contains('TAKEN')?'Username مستخدم بالفعل':'فشل الحفظ: $e')));}finally{if(mounted)setState(()=>busy=false);}}
@override Widget build(BuildContext c)=>Scaffold(appBar:widget.first?null:AppBar(title:const Text('تعديل الحساب')),body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[if(widget.first)const Text('TOKO',style:TextStyle(fontSize:30,fontWeight:FontWeight.w900)),const SizedBox(height:20),GestureDetector(onTap:choose,child:CircleAvatar(radius:55,backgroundImage:picked!=null?FileImage(File(picked!.path)) as ImageProvider:photo!=null?NetworkImage(photo!):null,child:picked==null&&photo==null?const Icon(Icons.add_a_photo):null)),TextButton(onPressed:choose,child:const Text('تغيير الصورة')),TextField(controller:n,decoration:const InputDecoration(labelText:'الاسم')),const SizedBox(height:12),TextField(controller:u,decoration:const InputDecoration(labelText:'Username',prefixText:'@')),const SizedBox(height:20),SizedBox(width:double.infinity,child:FilledButton(onPressed:busy?null:save,style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black),child:Text(busy?'جارٍ الحفظ':'حفظ')))])))));}

class Home extends StatefulWidget{const Home({super.key,required this.profile});final Map<String,dynamic> profile;@override State<Home> createState()=>_HomeState();}
class _HomeState extends State<Home>{int tab=0;Future<void> open(Map<String,dynamic> peer)async{final ids=[auth.currentUser!.uid,peer['uid'].toString()]..sort();final id=ids.join('_');await db.collection('chats').doc(id).set({'participants':ids,'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));if(mounted)Navigator.push(context,MaterialPageRoute(builder:(_)=>Chat(chatId:id,peer:peer)));} @override Widget build(BuildContext c){final pages=[Chats(onOpen:open),Search(onOpen:open),const Feed(profile:widget.profile),Profile(profile:widget.profile)];return Scaffold(appBar:AppBar(title:const Text('TOKO',style:TextStyle(fontWeight:FontWeight.w900,letterSpacing:2))),body:pages[tab],bottomNavigationBar:NavigationBar(backgroundColor:const Color(0xff111111),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[NavigationDestination(icon:Icon(Icons.chat),label:'المحادثات'),NavigationDestination(icon:Icon(Icons.search),label:'بحث'),NavigationDestination(icon:Icon(Icons.public),label:'المنشورات'),NavigationDestination(icon:Icon(Icons.person),label:'حسابي') ]));}}


class Feed extends StatefulWidget {
  const Feed({super.key, required this.profile});
  final Map<String,dynamic> profile;
  @override State<Feed> createState()=>_FeedState();
}
class _FeedState extends State<Feed> {
  final postText=TextEditingController();
  final storyText=TextEditingController();
  bool busy=false;
  String get uid=>auth.currentUser!.uid;
  Future<void> publish() async {
    final value=postText.text.trim();
    if(value.isEmpty)return;
    setState(()=>busy=true);
    try {
      await db.collection('posts').add({
        'uid':uid,'name':widget.profile['name']??'مستخدم',
        'username':widget.profile['username']??'',
        'text':value,'likes':<String>[],
        'createdAt':FieldValue.serverTimestamp(),
      });
      postText.clear();
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر نشر المنشور')));
    } finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> addStory() async {
    final value=storyText.text.trim();
    if(value.isEmpty)return;
    setState(()=>busy=true);
    try {
      await db.collection('stories').add({
        'uid':uid,'name':widget.profile['name']??'مستخدم',
        'username':widget.profile['username']??'',
        'text':value,'createdAt':FieldValue.serverTimestamp(),
        'expiresAt':Timestamp.fromDate(DateTime.now().add(const Duration(hours:24))),
      });
      storyText.clear();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تم نشر الحالة لمدة 24 ساعة')));
    } catch (_) {
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر نشر الحالة')));
    } finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> like(DocumentSnapshot<Map<String,dynamic>> doc) async {
    final data=doc.data()??{};
    final likes=List<String>.from(data['likes']??[]);
    if(likes.contains(uid)){likes.remove(uid);}else{likes.add(uid);}
    try{await doc.reference.update({'likes':likes});}catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر تسجيل الإعجاب')));
    }
  }
  @override Widget build(BuildContext context)=>ListView(
    padding:const EdgeInsets.all(14),
    children:[
      const Text('الحالات',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      Row(children:[
        Expanded(child:TextField(controller:storyText,maxLength:180,decoration:const InputDecoration(hintText:'اكتب حالة تختفي بعد 24 ساعة',counterText:''))),
        IconButton.filled(onPressed:busy?null:addStory,icon:const Icon(Icons.add_circle)),
      ]),
      SizedBox(height:105,child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:db.collection('stories').orderBy('createdAt',descending:true).limit(50).snapshots(),
        builder:(context,s){
          if(s.hasError)return const Center(child:Text('تعذر تحميل الحالات'));
          if(!s.hasData)return const Center(child:CircularProgressIndicator());
          final now=DateTime.now();
          final docs=s.data!.docs.where((d){
            final t=d.data()['expiresAt'];
            return t is Timestamp && t.toDate().isAfter(now);
          }).toList();
          if(docs.isEmpty)return const Center(child:Text('لا توجد حالات حالياً'));
          return ListView(scrollDirection:Axis.horizontal,children:docs.map((d){
            final x=d.data();
            return SizedBox(width:112,child:Card(child:InkWell(
              onTap:()=>showDialog(context:context,builder:(_)=>AlertDialog(
                title:Text(x['name']??'حالة'),
                content:Text(x['text']??''),
              )),
              child:Padding(padding:const EdgeInsets.all(9),child:Column(
                mainAxisAlignment:MainAxisAlignment.center,
                children:[const Icon(Icons.circle, size:25),Text(x['name']??'مستخدم',maxLines:1,overflow:TextOverflow.ellipsis),Text(x['text']??'',maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center)],
              )),
            )));
          }).toList());
        },
      )),
      const Divider(height:28),
      const Text('المنشورات',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      TextField(controller:postText,minLines:2,maxLines:5,maxLength:2000,decoration:const InputDecoration(hintText:'بماذا تفكر؟',border:OutlineInputBorder())),
      Align(alignment:Alignment.centerLeft,child:FilledButton.icon(
        onPressed:busy?null:publish,icon:const Icon(Icons.send),label:Text(busy?'جارٍ النشر':'نشر'),
      )),
      const SizedBox(height:10),
      StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
        stream:db.collection('posts').orderBy('createdAt',descending:true).limit(50).snapshots(),
        builder:(context,s){
          if(s.hasError)return const Padding(padding:EdgeInsets.all(20),child:Text('تعذر تحميل المنشورات'));
          if(!s.hasData)return const Center(child:CircularProgressIndicator());
          if(s.data!.docs.isEmpty)return const Padding(padding:EdgeInsets.all(20),child:Text('لا توجد منشورات بعد'));
          return Column(children:s.data!.docs.map((d){
            final x=d.data(), likes=List<String>.from(x['likes']??[]);
            final mine=x['uid']==uid;
            return Card(margin:const EdgeInsets.only(bottom:10),child:Padding(
              padding:const EdgeInsets.all(13),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[const CircleAvatar(child:Icon(Icons.person)),const SizedBox(width:9),Expanded(child:Text('${x['name']??'مستخدم'}  @${x['username']??''}',style:const TextStyle(fontWeight:FontWeight.bold))),if(mine)IconButton(
                  icon:const Icon(Icons.delete_outline),
                  onPressed:()async{try{await d.reference.delete();}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف المنشور')));}},
                )]),
                const SizedBox(height:9),
                Text(x['text']??''),
                Row(children:[IconButton(onPressed:()=>like(d),icon:Icon(likes.contains(uid)?Icons.favorite:Icons.favorite_border)),Text('${likes.length}')]),
              ]),
            ));
          }).toList());
        },
      ),
    ],
  );
}

class Avatar extends StatelessWidget{const Avatar(this.url,{super.key,this.radius=23});final String? url;final double radius;@override Widget build(BuildContext c){ImageProvider? image;if(url!=null&&url!.isNotEmpty){if(url!.startsWith('data:image/')){final parts=url!.split(',');if(parts.length==2){try{image=MemoryImage(base64Decode(parts[1]));}catch(_){}}}else{image=NetworkImage(url!);}}return CircleAvatar(radius:radius,backgroundImage:image,child:image==null?const Icon(Icons.person):null);}}
class Chats extends StatelessWidget{const Chats({super.key,required this.onOpen});final Future<void> Function(Map<String,dynamic>) onOpen;@override Widget build(BuildContext c){final uid=auth.currentUser!.uid;return StreamBuilder(stream:db.collection('chats').where('participants',arrayContains:uid).orderBy('updatedAt',descending:true).snapshots(),builder:(c,s){if(s.hasError)return const Center(child:Text('تعذر تحميل المحادثات'));if(!s.hasData)return const Center(child:CircularProgressIndicator());if(s.data!.docs.isEmpty)return const Center(child:Text('لا توجد محادثات. ابحث عن شخص بالـ Username.'));return ListView(children:s.data!.docs.where((chat)=>!List<String>.from(chat.data()['hiddenFor']??[]).contains(uid)).map<Widget>((chat){final ids=List<String>.from(chat.data()['participants']);final other=ids.firstWhere((x)=>x!=uid,orElse:()=>uid);return FutureBuilder(future:db.collection('users').doc(other).get(),builder:(c,p){if(!p.hasData||!p.data!.exists)return const SizedBox.shrink();final user=p.data!.data()!;return ListTile(leading:Avatar(user['photoUrl']),title:Text(user['name']??'مستخدم'),subtitle:Text('@${user['username']??''} · ${chat.data()['lastMessage']??''}'),onTap:()=>onOpen(user));});}).toList());});}}
class Search extends StatefulWidget{const Search({super.key,required this.onOpen});final Future<void> Function(Map<String,dynamic>) onOpen;@override State<Search> createState()=>_SearchState();}
class _SearchState extends State<Search>{final c=TextEditingController();Map<String,dynamic>? user;String? msg;bool busy=false;Future<void> find()async{final key=c.text.trim().replaceFirst('@','').toLowerCase();if(key.isEmpty)return;setState(()=>{busy=true,user=null,msg=null});try{final d=await db.collection('usernames').doc(key).get();if(d.exists){final p=await db.collection('users').doc(d.data()!['uid']).get();if(p.exists&&p.id!=auth.currentUser!.uid)user=p.data();else msg='هذا حسابك';}else msg='لا يوجد حساب بهذا الـ Username';}catch(_){msg='تعذر البحث';}if(mounted)setState(()=>busy=false);}
@override Widget build(BuildContext c)=>Padding(padding:const EdgeInsets.all(18),child:Column(children:[const Align(alignment:Alignment.centerRight,child:Text('ابحث عن شخص',style:TextStyle(fontSize:21,fontWeight:FontWeight.bold))),const SizedBox(height:14),Row(children:[Expanded(child:TextField(controller:this.c,onSubmitted:(_)=>find(),decoration:const InputDecoration(prefixText:'@',hintText:'username'))),IconButton.filled(onPressed:busy?null:find,icon:const Icon(Icons.search))]),if(busy)const CircularProgressIndicator(),if(msg!=null)Text(msg!),if(user!=null)Card(child:ListTile(leading:Avatar(user!['photoUrl']),title:Text(user!['name']??''),subtitle:Text('@${user!['username']}'),trailing:const Icon(Icons.chat),onTap:()=>widget.onOpen(user!)))]));}
class Profile extends StatelessWidget{const Profile({super.key,required this.profile});final Map<String,dynamic> profile;@override Widget build(BuildContext c)=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Avatar(profile['photoUrl'],radius:48),const SizedBox(height:12),Text(profile['name']??'',style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),Text('@${profile['username']??''}'),const SizedBox(height:18),FilledButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute(builder:(_)=>ProfileEditor(initial:profile,onDone:()async{}))),icon:const Icon(Icons.edit),label:const Text('تعديل الحساب'))]));}

class Chat extends StatefulWidget{const Chat({super.key,required this.chatId,required this.peer});final String chatId;final Map<String,dynamic> peer;@override State<Chat> createState()=>_ChatState();}
class _ChatState extends State<Chat>{final c=TextEditingController();bool busy=false;Future<void> send(Map<String,dynamic> data)async{if(busy)return;setState(()=>busy=true);try{final ref=db.collection('chats').doc(widget.chatId);await ref.collection('messages').add({...data,'senderId':auth.currentUser!.uid,'createdAt':FieldValue.serverTimestamp()});await ref.set({'lastMessage':data['text']??(data['type']=='image'?'📷 صورة':'🎬 فيديو'),'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('فشل الإرسال')));}finally{if(mounted)setState(()=>busy=false);}}
Future<void> textSend()async{final v=c.text.trim();if(v.isEmpty)return;c.clear();await send({'type':'text','text':v});}
Future<void> deleteMessage(QueryDocumentSnapshot<Map<String,dynamic>> d,bool everyone)async{
 final uid=auth.currentUser!.uid; final m=d.data();
 if(everyone && m['senderId']!=uid)return;
 try{
  if(everyone){
   if(m['url'] is String){try{await store.refFromURL(m['url']).delete();}catch(_){}}
   await d.reference.delete();
  }else{
   final hidden=List<String>.from(m['hiddenFor']??[]);
   if(!hidden.contains(uid))hidden.add(uid);
   await d.reference.update({'hiddenFor':hidden});
  }
 }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف العنصر')));}
}
Future<void> hideChat()async{
 try{
  final ref=db.collection('chats').doc(widget.chatId);
  final snap=await ref.get();final hidden=List<String>.from(snap.data()?['hiddenFor']??[]);
  final uid=auth.currentUser!.uid;if(!hidden.contains(uid))hidden.add(uid);
  await ref.update({'hiddenFor':hidden});
  if(mounted)Navigator.pop(context);
 }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حذف المحادثة')));}
}
Future<void> media(bool video)async{final x=video?await ImagePicker().pickVideo(source:ImageSource.gallery):await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:80);if(x==null)return;setState(()=>busy=true);try{final ext=video?'mp4':'jpg';final ref=store.ref('chat_media/${widget.chatId}/${DateTime.now().microsecondsSinceEpoch}.$ext');await ref.putFile(File(x.path));final url=await ref.getDownloadURL();await send({'type':video?'video':'image','url':url,'text':video?'فيديو':'صورة'});}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('فشل رفع الملف.')));}finally{if(mounted)setState(()=>busy=false);}}
@override Widget build(BuildContext buildContext){final uid=auth.currentUser!.uid;return Scaffold(appBar:AppBar(title:Row(children:[Avatar(widget.peer['photoUrl'],radius:18),const SizedBox(width:9),Text(widget.peer['name']??'محادثة')]),actions:[PopupMenuButton<String>(onSelected:(v){if(v=='hide')hideChat();},itemBuilder:(_)=>const[PopupMenuItem(value:'hide',child:Text('حذف المحادثة لديّ'))])]),body:Column(children:[Expanded(child:StreamBuilder(stream:db.collection('chats').doc(widget.chatId).collection('messages').orderBy('createdAt').snapshots(),builder:(c,s){if(!s.hasData)return const Center(child:CircularProgressIndicator());return ListView(padding:const EdgeInsets.all(12),children:s.data!.docs.where((d)=>!List<String>.from(d.data()['hiddenFor']??[]).contains(uid)).map<Widget>((d){final m=d.data(),mine=m['senderId']==uid,type=m['type']??'text';Widget child=type=='image'?Image.network(m['url'],width:220):type=='video'?SelectableText('فيديو: ${m['url']}'):Text(m['text']??'',style:TextStyle(color:mine?Colors.black:Colors.white));return GestureDetector(onLongPress:(){showModalBottomSheet(context:context,builder:(ctx)=>SafeArea(child:Wrap(children:[ListTile(leading:const Icon(Icons.visibility_off),title:const Text('حذف لديّ فقط'),onTap:(){Navigator.pop(ctx);deleteMessage(d,false);}),if(mine)ListTile(leading:const Icon(Icons.delete_forever),title:const Text('حذف لدى الجميع'),onTap:(){Navigator.pop(ctx);showDialog(context:context,builder:(dc)=>AlertDialog(title:const Text('حذف الرسالة؟'),content:const Text('سيتم حذفها لدى الطرفين.'),actions:[TextButton(onPressed:()=>Navigator.pop(dc),child:const Text('إلغاء')),FilledButton(onPressed:(){Navigator.pop(dc);deleteMessage(d,true);},child:const Text('حذف'))]));})])));},child:Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.symmetric(vertical:5),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:mine?Colors.white:const Color(0xff252525),borderRadius:BorderRadius.circular(15)),child:child)));}).toList());})),SafeArea(top:false,child:Row(children:[IconButton(onPressed:busy?null:()=>media(false),icon:const Icon(Icons.image)),IconButton(onPressed:busy?null:()=>media(true),icon:const Icon(Icons.video_library)),Expanded(child:TextField(controller:c,minLines:1,maxLines:4,decoration:const InputDecoration(hintText:'اكتب رسالة...'))),IconButton.filled(onPressed:busy?null:textSend,icon:const Icon(Icons.send),style:IconButton.styleFrom(backgroundColor:Colors.white,foregroundColor:Colors.black))]))]));}}
