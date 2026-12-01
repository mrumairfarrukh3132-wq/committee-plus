import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'firebase_options.dart';

const ownerEmail = 'umairfarrukh3132@gmail.com';
final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const CommitteePlusApp());
}

class CommitteePlusApp extends StatelessWidget {
  const CommitteePlusApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Committee Plus', debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      splashColor: const Color(0xFF8062EA).withOpacity(.18),
      highlightColor: const Color(0xFF8062EA).withOpacity(.10),
      hoverColor: const Color(0xFF8062EA).withOpacity(.08),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6C4CE4), brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFFF6F7FC),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF6F7FC), foregroundColor: Color(0xFF201A35),
        elevation: 0, centerTitle: false, titleTextStyle: TextStyle(
          color: Color(0xFF201A35), fontSize: 21, fontWeight: FontWeight.w800)),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Color(0xFFE8E6F2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Color(0xFF6C4CE4), width: 1.5)),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF6C4CE4), foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        overlayColor: const Color(0xFF8062EA),
        animationDuration: const Duration(milliseconds: 180),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
    ),
    home: const SplashGate(),
  );
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}
class _SplashGateState extends State<SplashGate> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _turn;
  late final Animation<double> _scale;
  bool _showApp = false;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _turn = Tween<double>(begin: -1.0, end: 0).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _scale = Tween<double>(begin: .30, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 2300), () {
      if (mounted) setState(() => _showApp = true);
    });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (_showApp) return const AuthGate();
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Opacity(
          opacity: _fade.value,
          child: Transform.rotate(
            angle: _turn.value,
            child: Transform.scale(scale: _scale.value, child: child),
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 112, height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFFFFE8A3), Color(0xFFFFC542), Color(0xFF9B6B14)]),
              boxShadow: [BoxShadow(color: const Color(0xFFFFC107).withOpacity(.42),
                blurRadius: 42, spreadRadius: 8, offset: const Offset(0, 10))],
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF33230A), size: 54),
          ),
          const SizedBox(height: 22),
          const Text('COMMITTEE PLUS', style: TextStyle(color: Colors.white,
            fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 7),
          const Text('SMART COMMITTEE', style: TextStyle(color: Color(0xFFB8A9E9),
            fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 3)),
        ]),
      )),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: auth.authStateChanges(),
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) return const Loading();
      return s.data == null ? const LoginPage() : ProfileGate(user: s.data!);
    },
  );
}
class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class ProfileGate extends StatelessWidget {
  final User user;
  const ProfileGate({super.key, required this.user});
  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ensureProfile(user),
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) return const Loading();
      if (s.hasError) return ErrorPage(error: s.error.toString());
      return HomePage(user: user);
    },
  );
}
Future<void> _ensureProfile(User user) async {
  final ref = db.collection('users').doc(user.uid);
  final snap = await ref.get();
  if (!snap.exists) {
    final role = (user.email ?? '').toLowerCase() == ownerEmail ? 'owner' : 'member';
    await ref.set({'name': user.displayName ?? (user.email ?? 'User').split('@').first,
      'email': user.email ?? '', 'role': role, 'active': true,
      'createdAt': FieldValue.serverTimestamp()});
  } else if ((user.email ?? '').toLowerCase() == ownerEmail && snap.data()?['role'] != 'owner') {
    await ref.update({'role':'owner'});
  }
}
class ErrorPage extends StatelessWidget {
  final String error;
  const ErrorPage({super.key, required this.error});
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Padding(
    padding: const EdgeInsets.all(24), child: Text('Firebase error: $error'))));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  final email = TextEditingController();
  final password = TextEditingController();
  late final AnimationController _intro;
  late final AnimationController _glow;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool busy = false, signup = false, _hidePassword = true, _lampOn = true;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
    _fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, .12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _intro, curve: Curves.easeOutCubic));
    _intro.forward();
  }

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6) {
      msg(context, 'درست Email اور کم از کم 6 حروف کا Password درج کریں');
      return;
    }
    setState(() => busy = true);
    try {
      if (signup) {
        final c = await auth.createUserWithEmailAndPassword(
          email: email.text.trim(), password: password.text);
        await _ensureProfile(c.user!);
      } else {
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) msg(context, e.message ?? e.code);
    } catch (e) {
      if (mounted) msg(context, e.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    _intro.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF0D1117);
    const fieldBg = Color(0xFF161B22);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 390),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(25, 34, 25, 26),
                    decoration: BoxDecoration(
                      color: const Color(0xFF111820),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white.withOpacity(.07)),
                      boxShadow: [BoxShadow(
                        color: Colors.black.withOpacity(.35),
                        blurRadius: 38, offset: const Offset(0, 18))],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _lampOn = !_lampOn),
                          child: AnimatedBuilder(
                            animation: _glow,
                            builder: (context, child) {
                              final blur = _lampOn ? 18 + (_glow.value * 22) : 5.0;
                              return Container(
                                width: 82, height: 82,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(center: const Alignment(-.28, -.35),
                                    radius: .95, colors: _lampOn
                                      ? const [Color(0xFFFFF2C7), Color(0xFFFFD369), Color(0xFFE3A91C)]
                                      : const [Color(0xFFB9C0CC), Color(0xFF697386), Color(0xFF3B4350)]),
                                  boxShadow: [BoxShadow(
                                    color: const Color(0xFFFFC107).withOpacity(_lampOn ? .35 + _glow.value * .35 : .04),
                                    blurRadius: blur, spreadRadius: _lampOn ? _glow.value * 5 : 0)],
                                ),
                                child: AnimatedRotation(
                                  turns: _lampOn ? .5 : 0,
                                  duration: const Duration(milliseconds: 650),
                                  curve: Curves.elasticOut,
                                  child: Transform.rotate(
                                    angle: (_glow.value - .5) * .10,
                                    child: Icon(Icons.lightbulb_rounded,
                                      color: _lampOn ? const Color(0xFF59420B) : const Color(0xFF202633), size: 42),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 9),
                        const Text('TAP THE LAMP',
                          style: TextStyle(color: Color(0xFF8B96A5), fontSize: 9,
                            fontWeight: FontWeight.w800, letterSpacing: 2)),
                        const SizedBox(height: 16),
                        Text(signup ? 'Create Account' : 'Welcome Back',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white,
                            fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: .2)),
                        const SizedBox(height: 8),
                        Text(signup ? 'Join Committee Plus today' : 'Login to your Committee Plus account',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF9BA7B4), fontSize: 13)),
                        const SizedBox(height: 30),
                        TextField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Email Address',
                            hintStyle: const TextStyle(color: Color(0xFF89939F)),
                            prefixIcon: const Icon(Icons.person_outline_rounded, color: Color(0xFF9BA7B4)),
                            filled: true, fillColor: fieldBg,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.white.withOpacity(.06))),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF00AAFF), width: 1.4)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: password,
                          obscureText: _hidePassword,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Password',
                            hintStyle: const TextStyle(color: Color(0xFF89939F)),
                            prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xFF9BA7B4)),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hidePassword = !_hidePassword),
                              icon: Icon(_hidePassword ? Icons.visibility_off : Icons.visibility,
                                color: const Color(0xFF9BA7B4))),
                            filled: true, fillColor: fieldBg,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.white.withOpacity(.06))),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF00AAFF), width: 1.4)),
                          ),
                          onSubmitted: (_) => busy ? null : submit(),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity, height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00AAFF), Color(0xFF007BFF)],
                                begin: Alignment.centerLeft, end: Alignment.centerRight),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(
                                color: const Color(0xFF00AAFF).withOpacity(.22),
                                blurRadius: 16, offset: const Offset(0, 6))],
                            ),
                            child: ElevatedButton(
                              onPressed: busy ? null : submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.white24,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                              child: busy
                                ? const SizedBox(width: 22, height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(signup ? 'CREATE ACCOUNT' : 'LOGIN',
                                    style: const TextStyle(color: Colors.white,
                                      fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: busy ? null : () => setState(() => signup = !signup),
                          child: Text(
                            signup ? 'Already have an account? Login' : 'Create a new account',
                            style: const TextStyle(color: Color(0xFF55BFFF), fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 10),
                        const Text('COMMITTEE PLUS',
                          style: TextStyle(color: Color(0xFF65717E),
                            fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void msg(BuildContext c, String s) {
  final ok = RegExp(r'بنی|محفوظ|کامیاب|success|saved|approved', caseSensitive: false).hasMatch(s);
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF211B38),
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      duration: const Duration(seconds: 3),
      content: Row(children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.info_rounded,
          color: ok ? const Color(0xFF70E0A1) : const Color(0xFFC7B8FF)),
        const SizedBox(width: 10),
        Expanded(child: Text(s, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
      ]),
    ));
}
String money(dynamic v) => 'Rs. ${(v is num ? v : 0).toStringAsFixed(0)}';
Future<String> addDoc(String collection, Map<String,dynamic> data) async {
  final ref = await db.collection(collection).add({...data, 'createdAt':FieldValue.serverTimestamp(), 'createdBy':auth.currentUser!.uid});
  return ref.id;
}
Future<String?> askText(BuildContext context, String title, {String hint=''}) async {
  final c=TextEditingController();
  return showDialog<String>(context:context, builder:(ctx)=>AlertDialog(
    title:Text(title), content:TextField(controller:c, decoration:InputDecoration(hintText:hint)),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx), child:const Text('Cancel')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()), child:const Text('Save'))]));
}

class HomePage extends StatefulWidget {
  final User user;
  const HomePage({super.key, required this.user});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> {
  int tab=0;
  void go(Widget page)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
  @override
  Widget build(BuildContext context)=>StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:db.collection('users').doc(widget.user.uid).snapshots(),
    builder:(context,s){
      if(!s.hasData)return const Loading();
      final p=s.data!.data()??{};
      final role=p['role']??'member';
      final owner=role=='owner', manager=owner||role=='admin';
      return Scaffold(
        drawer: Drawer(
          child: SafeArea(
            child: Column(
              children: [
                UserAccountsDrawerHeader(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF24164F), Color(0xFF7656E8)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                  ),
                  accountName: Text((p['name'] ?? 'Member').toString()),
                  accountEmail: Text(widget.user.email ?? ''),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Text(
                      ((p['name'] ?? 'M').toString().isNotEmpty
                        ? (p['name'] ?? 'M').toString()[0].toUpperCase() : 'M'),
                      style: const TextStyle(color: Color(0xFF6040D2),
                        fontSize: 25, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.home_rounded),
                  title: const Text('Home'),
                  selected: tab == 0,
                  onTap: () { Navigator.pop(context); setState(() => tab = 0); },
                ),
                ListTile(
                  leading: const Icon(Icons.grid_view_rounded),
                  title: const Text('Services'),
                  selected: tab == 1,
                  onTap: () { Navigator.pop(context); setState(() => tab = 1); },
                ),
                ListTile(
                  leading: const Icon(Icons.person_rounded),
                  title: const Text('Profile'),
                  selected: tab == 2,
                  onTap: () { Navigator.pop(context); setState(() => tab = 2); },
                ),
                ListTile(
                  leading: const Icon(Icons.groups_rounded),
                  title: const Text('Committees'),
                  onTap: () { Navigator.pop(context); go(const CommitteesPage(manager: false)); },
                ),
                const Spacer(),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.switch_account_rounded, color: Color(0xFF7050D9)),
                  title: const Text('Switch Account'),
                  subtitle: const Text('Sign out and log in with another account'),
                  onTap: () async { Navigator.pop(context); await auth.signOut(); },
                ),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                  title: const Text('Log Out'),
                  onTap: () async { Navigator.pop(context); await auth.signOut(); },
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        appBar:AppBar(toolbarHeight:68,title:Row(children:[
          Container(width:42,height:42,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF6040D2),Color(0xFF9B80F3)]),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.account_balance_wallet_rounded,color:Colors.white)),
          const SizedBox(width:11),
          const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Committee Plus',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:Color(0xFF211B38))),
            Text('SMART COMMITTEE',style:TextStyle(fontSize:9,letterSpacing:1.5,fontWeight:FontWeight.w800,color:Color(0xFF89839B))),
          ]),
        ]),actions:[IconButton(onPressed:()=>auth.signOut(),icon:const Icon(Icons.logout_rounded)),const SizedBox(width:5)]),
        body:IndexedStack(index:tab,children:[
          _home(p,role,owner,manager),
          _services(owner,manager),
          _profile(p,role),
        ]),
        bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),backgroundColor:Colors.white,indicatorColor:const Color(0xFFEDE8FF),destinations:const[
          NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home_rounded),label:'Home'),
          NavigationDestination(icon:Icon(Icons.grid_view_rounded),selectedIcon:Icon(Icons.apps_rounded),label:'Services'),
          NavigationDestination(icon:Icon(Icons.person_outline_rounded),selectedIcon:Icon(Icons.person_rounded),label:'Profile'),
        ]),
      );
    },
  );

  Widget _home(Map<String,dynamic> p,String role,bool owner,bool manager) {
    final paymentStream = owner
      ? db.collection('payments').snapshots()
      : role == 'admin'
        ? db.collection('payments').where('createdBy',isEqualTo:widget.user.uid).snapshots()
        : db.collection('payments').where('memberUid',isEqualTo:widget.user.uid).snapshots();
    return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream: db.collection('committees').snapshots(),
      builder: (context, committeeSnap) {
        return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
          stream: paymentStream,
          builder: (context, paymentSnap) {
            final committees = committeeSnap.data?.docs ?? [];
            final payments = paymentSnap.data?.docs ?? [];
            final total = payments.fold<num>(0,(sum,d) =>
              sum + ((d.data()['totalAmount'] as num?) ?? (d.data()['amount'] as num?) ?? 0));
            final pending = payments.where((d) =>
              (d.data()['status'] ?? '').toString().toLowerCase() == 'pending').length;
            final approved = payments.where((d) =>
              ['approved','paid','accepted'].contains((d.data()['status'] ?? '').toString().toLowerCase())).length;
            final name = (p['name'] ?? 'Member').toString();
            return ListView(
              padding: const EdgeInsets.fromLTRB(18,10,18,28),
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin:0,end:1),
                  duration: const Duration(milliseconds:850),
                  curve: Curves.easeOutCubic,
                  builder:(context,v,child)=>Opacity(
                    opacity:v,
                    child:Transform.translate(offset:Offset(0,18*(1-v)),child:child)),
                  child: Row(children:[
                    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      const Text('GOOD DAY 👋',style:TextStyle(fontSize:10,
                        letterSpacing:1.7,fontWeight:FontWeight.w900,color:Color(0xFF8B83A0))),
                      const SizedBox(height:4),
                      Text('السلام علیکم، $name',maxLines:1,overflow:TextOverflow.ellipsis,
                        style:const TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:Color(0xFF241D3A))),
                      const SizedBox(height:3),
                      const Text('آپ کا مالی ڈیش بورڈ',style:TextStyle(fontSize:11,color:Color(0xFF8B849B))),
                    ])),
                    Container(width:48,height:48,
                      decoration:BoxDecoration(shape:BoxShape.circle,
                        gradient:const LinearGradient(colors:[Color(0xFF9F87F3),Color(0xFF5535C4)],
                          begin:Alignment.topLeft,end:Alignment.bottomRight),
                        boxShadow:[BoxShadow(color:const Color(0xFF6546D2).withOpacity(.28),
                          blurRadius:15,offset:const Offset(0,6))]),
                      child:Center(child:Text(name.isNotEmpty?name[0].toUpperCase():'M',
                        style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.w900)))),
                  ]),
                ),
                const SizedBox(height:18),
                TweenAnimationBuilder<double>(
                  tween:Tween(begin:.86,end:1),duration:const Duration(milliseconds:1050),
                  curve:Curves.easeOutBack,
                  builder:(context,v,child)=>Transform.scale(scale:v,child:child),
                  child:Container(
                    padding:const EdgeInsets.all(21),
                    decoration:BoxDecoration(
                      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
                        colors:[Color(0xFF24164F),Color(0xFF5133B9),Color(0xFF8062E9)]),
                      borderRadius:BorderRadius.circular(27),
                      boxShadow:[BoxShadow(color:const Color(0xFF6042C9).withOpacity(.27),
                        blurRadius:26,offset:const Offset(0,13))]),
                    child:Stack(children:[
                      Positioned(right:-25,top:-38,child:Container(width:145,height:145,
                        decoration:BoxDecoration(shape:BoxShape.circle,
                          border:Border.all(color:Colors.white.withOpacity(.10),width:18)))),
                      Positioned(right:38,bottom:-55,child:Container(width:100,height:100,
                        decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white.withOpacity(.055)))),
                      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                        Row(children:[
                          const Expanded(child:Text('TOTAL PAYMENT ACTIVITY',
                            style:TextStyle(color:Colors.white70,fontSize:9,
                              letterSpacing:1.5,fontWeight:FontWeight.w900))),
                          Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
                            decoration:BoxDecoration(color:Colors.white.withOpacity(.15),
                              borderRadius:BorderRadius.circular(20)),
                            child:Text(role.toUpperCase(),style:const TextStyle(color:Colors.white,
                              fontSize:9,fontWeight:FontWeight.w900))),
                        ]),
                        const SizedBox(height:17),
                        Text(money(total),style:const TextStyle(color:Colors.white,
                          fontSize:31,fontWeight:FontWeight.w900,letterSpacing:.2)),
                        const SizedBox(height:4),
                        const Text('ریکارڈ میں موجود ادائیگیوں کی مجموعی رقم',
                          style:TextStyle(color:Colors.white70,fontSize:10)),
                        const SizedBox(height:19),
                        Row(children:[
                          _heroMetric('COMMITTEES','${committees.length}',Icons.groups_rounded),
                          const SizedBox(width:10),
                          _heroMetric('PAYMENTS','${payments.length}',Icons.receipt_long_rounded),
                          const SizedBox(width:10),
                          _heroMetric('PENDING','$pending',Icons.hourglass_top_rounded),
                        ]),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height:23),
                Row(children:[
                  const Expanded(child:Text('آپ کا خلاصہ',style:TextStyle(fontSize:17,
                    fontWeight:FontWeight.w900,color:Color(0xFF241D3A)))),
                  Text('${payments.length} ریکارڈز',style:const TextStyle(fontSize:10,
                    color:Color(0xFF8B849B),fontWeight:FontWeight.w700)),
                ]),
                const SizedBox(height:9),
                Row(children:[
                  Expanded(child:statCard('کمیٹیاں','${committees.length}',Icons.account_balance_rounded)),
                  Expanded(child:statCard('منظور شدہ','${approved}',Icons.verified_rounded)),
                  Expanded(child:statCard('زیرِ التواء','${pending}',Icons.pending_actions_rounded)),
                ]),
                const SizedBox(height:18),
                Row(children:[
                  const Expanded(child:Text('فوری سروسز',style:TextStyle(fontSize:17,
                    fontWeight:FontWeight.w900,color:Color(0xFF241D3A)))),
                  TextButton(onPressed:()=>setState(()=>tab=1),
                    child:const Text('سب دیکھیں')),
                ]),
                GridView.count(
                  crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
                  mainAxisSpacing:10,crossAxisSpacing:10,childAspectRatio:1.52,
                  children: manager ? [
                    if(owner) _bankAction('نئی کمیٹی',Icons.add_business_rounded,()=>go(const AddCommitteePage()),0),
                    _bankAction('ادائیگیاں',Icons.fact_check_rounded,()=>go(const PaymentApprovalsPage()),1),
                    _bankAction('کمیٹی چیٹ',Icons.forum_rounded,()=>go(const ChatPage()),2),
                    _bankAction('رپورٹس',Icons.analytics_rounded,()=>go(const ReportsPage()),3),
                  ] : [
                    _bankAction('قسط جمع کریں',Icons.add_card_rounded,()=>go(const SubmitPaymentPage()),0),
                    _bankAction('میری ادائیگیاں',Icons.receipt_long_rounded,()=>go(const MyPaymentsPage()),1),
                    _bankAction('کمیٹی میں شامل ہوں',Icons.group_add_rounded,()=>go(const JoinCommitteePage()),2),
                    _bankAction('کمیٹی چیٹ',Icons.forum_rounded,()=>go(const ChatPage()),3),
                  ],
                ),
                const SizedBox(height:18),
                Container(
                  padding:const EdgeInsets.all(15),
                  decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(19),
                    border:Border.all(color:const Color(0xFFECE8F5)),
                    boxShadow:[BoxShadow(color:const Color(0xFF5B42B7).withOpacity(.045),
                      blurRadius:14,offset:const Offset(0,5))]),
                  child:Row(children:[
                    Container(width:38,height:38,decoration:BoxDecoration(
                      color:const Color(0xFFEFEAFF),borderRadius:BorderRadius.circular(12)),
                      child:const Icon(Icons.shield_moon_rounded,color:Color(0xFF7050D9))),
                    const SizedBox(width:11),
                    const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Text('محفوظ اور منظم',style:TextStyle(fontSize:12,fontWeight:FontWeight.w900,color:Color(0xFF30264D))),
                      SizedBox(height:3),
                      Text('آپ کی کمیٹی کی معلومات ایک جگہ، آسان اور محفوظ',
                        style:TextStyle(fontSize:10,color:Color(0xFF817B91))),
                    ])),
                    const Icon(Icons.verified_rounded,color:Color(0xFF43B982),size:21),
                  ]),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _heroMetric(String label,String value,IconData icon)=>Expanded(
    child:Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:10),
      decoration:BoxDecoration(color:Colors.white.withOpacity(.13),
        borderRadius:BorderRadius.circular(15),border:Border.all(color:Colors.white.withOpacity(.12))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:Colors.white,size:17),
        const SizedBox(height:7),
        Text(value,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.w900)),
        const SizedBox(height:2),
        Text(label,style:const TextStyle(color:Colors.white70,fontSize:8,fontWeight:FontWeight.w800)),
      ]),
    ),
  );

  Widget _bankAction(String title,IconData icon,VoidCallback onTap,int index) {
    final colors = <List<Color>>[
      [const Color(0xFF7656E8),const Color(0xFF5132C0)],
      [const Color(0xFF27A88A),const Color(0xFF13765F)],
      [const Color(0xFF4F8DEB),const Color(0xFF315FC0)],
      [const Color(0xFFE59A43),const Color(0xFFBD6C22)],
    ];
    return TweenAnimationBuilder<double>(
      tween:Tween(begin:0,end:1),duration:Duration(milliseconds:650+index*130),
      curve:Curves.easeOutBack,
      builder:(context,v,child)=>Transform.translate(
        offset:Offset(0,(1-v)*17),child:Opacity(opacity:v,child:child)),
      child:Material(
        color:Colors.white,borderRadius:BorderRadius.circular(20),
        child:InkWell(
          onTap:onTap,borderRadius:BorderRadius.circular(20),
          splashColor:colors[index].last.withOpacity(.16),
          child:Container(
            padding:const EdgeInsets.all(13),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),
              border:Border.all(color:const Color(0xFFEDEAF7)),
              boxShadow:[BoxShadow(color:colors[index].last.withOpacity(.055),
                blurRadius:13,offset:const Offset(0,5))]),
            child:Row(children:[
              Container(width:43,height:43,
                decoration:BoxDecoration(
                  gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
                    colors:colors[index]),
                  borderRadius:BorderRadius.circular(14),
                  boxShadow:[BoxShadow(color:colors[index].last.withOpacity(.28),
                    blurRadius:10,offset:const Offset(2,4))]),
                child:Icon(icon,color:Colors.white,size:22)),
              const SizedBox(width:10),
              Expanded(child:Text(title,maxLines:2,overflow:TextOverflow.ellipsis,
                style:const TextStyle(fontSize:11,fontWeight:FontWeight.w900,color:Color(0xFF30264D)))),
              const Icon(Icons.arrow_forward_ios_rounded,size:11,color:Color(0xFF9A93AD)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _services(bool owner,bool manager){
    final items=<Widget>[];
    if(manager){
      if(owner)items.add(_tile('نئی کمیٹی بنائیں',Icons.add_business,()=>go(const AddCommitteePage())));
      items.add(_tile('Pending ادائیگیاں قبول / مسترد کریں',Icons.fact_check,()=>go(const PaymentApprovalsPage())));
      items.add(_tile('اخراجات درج کریں',Icons.money_off,()=>go(const AddExpensePage())));
      if(owner)items.add(_tile('ممبرز اور Admin مینج کریں',Icons.manage_accounts,()=>go(OwnerUsersPage(owner:owner))));
      items.add(_tile('CNIC Verification Requests',Icons.verified_user,()=>go(const CnicVerificationRequestsPage())));
       items.add(_tile('شمولیت کی درخواستیں',Icons.how_to_reg,()=>go(const MembershipRequestsPage())));
      items.add(_tile('قرعہ اندازی',Icons.casino,()=>go(const DrawPage())));
      if(owner)items.add(_tile('رپورٹس',Icons.analytics,()=>go(const ReportsPage())));
      if(owner)items.add(_tile('Owner فیس سیٹنگز',Icons.percent,()=>go(const OwnerFeeSettingsPage())));
      if(owner)items.add(_tile('Owner فیس ریکارڈ',Icons.account_balance_wallet,()=>go(const OwnerFeeRecordsPage())));
      items.add(_tile('ادائیگی کے طریقے / بینک تفصیلات',Icons.account_balance,()=>go(const PaymentMethodsPage())));
      items.add(_tile('اعلانات',Icons.campaign,()=>go(const AnnouncementsPage(manager:true))));
    }else{
      items.add(_tile('میری معلومات / CNIC تصاویر',Icons.badge,()=>go(const CnicPage())));
      items.add(_tile('ادائیگی جمع کروائیں',Icons.payments,()=>go(const SubmitPaymentPage())));
      items.add(_tile('میری ادائیگیوں کی صورتحال',Icons.receipt_long,()=>go(const MyPaymentsPage())));
      items.add(_tile('کمیٹی میں شامل ہوں',Icons.group_add,()=>go(const JoinCommitteePage())));
      items.add(_tile('اعلانات',Icons.campaign,()=>go(const AnnouncementsPage(manager:false))));
    }
    items.add(_tile('کمیٹی کے حساب سے چیٹ',Icons.chat,()=>go(const ChatPage())));
    items.add(_tile('کمیٹیوں کی فہرست',Icons.list_alt,()=>go(const CommitteesPage(manager:false))));
    return ListView(padding:const EdgeInsets.fromLTRB(18,15,18,25),children:[const Text('تمام سروسز',style:TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:Color(0xFF241D3A))),const SizedBox(height:5),const Text('اپنے اکاؤنٹ کے مطابق سہولیات منتخب کریں',style:TextStyle(fontSize:12,color:Color(0xFF817B91))),const SizedBox(height:17),...items]);
  }

  Widget _profile(Map<String,dynamic> p,String role)=>ListView(padding:const EdgeInsets.all(20),children:[
    const SizedBox(height:15),
    Center(child:Container(width:88,height:88,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF6748D6),Color(0xFF9C82F2)]),borderRadius:BorderRadius.circular(30)),child:const Icon(Icons.person_rounded,color:Colors.white,size:48))),
    const SizedBox(height:15),
    Center(child:Text(p['name']??'Member',style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900,color:Color(0xFF241D3A)))),
    const SizedBox(height:5),
    Center(child:Text(widget.user.email??'',style:const TextStyle(fontSize:12,color:Color(0xFF817B91)))),
    const SizedBox(height:24),
    _tile('اکاؤنٹ کا کردار: ${role.toString().toUpperCase()}',Icons.verified_user,()=>{}),
    _tile('CNIC / ذاتی معلومات',Icons.badge,()=>go(const CnicPage())),
    _tile('اکاؤنٹ تبدیل کریں',Icons.switch_account,()=>auth.signOut()),
    _tile('لاگ آؤٹ',Icons.logout,()=>auth.signOut()),
    const SizedBox(height:18),
    const Center(child:Text('Committee Plus • Smart Committee Management',style:TextStyle(fontSize:10,color:Color(0xFF9A94A9)))),
  ]);

  Widget _quick(String title, IconData icon, VoidCallback fn) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: fn,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0ECFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: const Color(0xFF7050D9)),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF29223E),
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Color(0xFF9A93AD),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _tile(String title, IconData icon, VoidCallback fn) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: fn,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0ECFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: const Color(0xFF7050D9)),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF29223E),
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: Color(0xFF9A93AD),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget statCard(String title,String value,IconData icon)=>TweenAnimationBuilder<double>(
  tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:1400),curve:Curves.easeOutBack,
  builder:(context,v,child)=>Transform.translate(
    offset:Offset(0,(1-v)*12),
    child:Transform.scale(scale:.88+.12*v,child:Container(
      margin:const EdgeInsets.symmetric(horizontal:4,vertical:8),
      padding:const EdgeInsets.symmetric(vertical:18,horizontal:8),
      decoration:BoxDecoration(
        gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
          colors:[Colors.white,Color(0xFFF4F0FF)]),
        borderRadius:BorderRadius.circular(22),
        border:Border.all(color:const Color(0xFFE5DDFB)),
        boxShadow:[
          BoxShadow(color:const Color(0xFF6C4CE4).withOpacity(.13),blurRadius:20,offset:const Offset(0,10)),
          const BoxShadow(color:Colors.white,blurRadius:2,offset:Offset(-2,-2)),
        ]),
      child:Column(children:[
        SizedBox(width:68,height:68,child:Stack(alignment:Alignment.center,children:[
          Container(decoration:BoxDecoration(shape:BoxShape.circle,
            gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
              colors:[Color(0xFFE9E0FF),Color(0xFFFFFFFF),Color(0xFFD7C9FF)]),
            boxShadow:[BoxShadow(color:const Color(0xFF7656DF).withOpacity(.20),blurRadius:12,offset:const Offset(3,5))])),
          Padding(padding:const EdgeInsets.all(5),child:SizedBox.expand(child:CircularProgressIndicator(
            value:v*.92,strokeWidth:5,strokeCap:StrokeCap.round,
            backgroundColor:const Color(0xFFDCD4F3),
            valueColor:const AlwaysStoppedAnimation(Color(0xFF7656DF))))),
          Container(width:38,height:38,decoration:BoxDecoration(shape:BoxShape.circle,
            gradient:const LinearGradient(colors:[Color(0xFF9E83F2),Color(0xFF5737C6)],
              begin:Alignment.topLeft,end:Alignment.bottomRight),
            boxShadow:[BoxShadow(color:const Color(0xFF5634C2).withOpacity(.35),blurRadius:9,offset:const Offset(2,4))]),
            child:Icon(icon,color:Colors.white,size:20)),
        ])),
        const SizedBox(height:12),
        Text(value,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:17,color:Color(0xFF211B38))),
        const SizedBox(height:4),
        Text(title,style:const TextStyle(fontSize:10,color:Color(0xFF77728A)),textAlign:TextAlign.center),
      ]),
    )),
  ),
);
Widget actionTile(BuildContext c,String title,IconData icon,VoidCallback fn)=>Container(
  margin:const EdgeInsets.symmetric(vertical:6),
  decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFFEDEAF7))),
  child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:16,vertical:5),
    leading:Container(width:44,height:44,decoration:BoxDecoration(color:const Color(0xFFF0ECFF),borderRadius:BorderRadius.circular(14)),
      child:Icon(icon,color:const Color(0xFF7050D9),size:22)),
    title:Text(title,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w700,color:Color(0xFF28223D))),
    trailing:const Icon(Icons.arrow_forward_ios_rounded,size:15,color:Color(0xFF9A93AE)),onTap:fn));

class AddCommitteePage extends StatefulWidget {
 const AddCommitteePage({super.key});
 @override State<AddCommitteePage> createState()=>_AddCommitteePageState();
}
class _AddCommitteePageState extends State<AddCommitteePage> {
 final name=TextEditingController(), amount=TextEditingController(), members=TextEditingController(), details=TextEditingController(), adminUid=TextEditingController(), templateName=TextEditingController(), customDays=TextEditingController(text:'10');
 String frequency='monthly';
 DateTime startDate=DateTime.now().add(const Duration(days:14)), registrationDeadline=DateTime.now().add(const Duration(days:7));
 bool busy=false, saveAsTemplate=false;
 bool get isOwner => (auth.currentUser?.email??'').toLowerCase()==ownerEmail;
 int get intervalDays => frequency=='daily'?1:frequency=='weekly'?7:frequency=='monthly'?30:(int.tryParse(customDays.text)??10);
 @override void dispose(){name.dispose();amount.dispose();members.dispose();details.dispose();adminUid.dispose();templateName.dispose();customDays.dispose();super.dispose();}
 void applyTemplate(Map<String,dynamic> x){setState((){name.text=x['name']??'';amount.text=''+(x['installmentAmount']??x['monthlyAmount']??'').toString();members.text=''+(x['totalMembers']??x['months']??'').toString();details.text=x['details']??'';frequency=x['frequencyType']??'monthly';customDays.text=''+(x['intervalDays']??10).toString();});}
 Future<void> chooseDate(bool deadline) async {final picked=await showDatePicker(context:context,initialDate:deadline?registrationDeadline:startDate,firstDate:DateTime(2020),lastDate:DateTime(2100));if(picked!=null)setState(()=>deadline?registrationDeadline=picked:startDate=picked);}
 Future<void> save() async {
  final a=num.tryParse(amount.text), count=int.tryParse(members.text), days=intervalDays;
  if(name.text.trim().isEmpty||a==null||a<10||a>200000||count==null||count<2||days<1){msg(context,'نام، قسط (Rs. 10 تا 200,000) اور کم از کم 2 ممبرز درست درج کریں');return;}
  if(!registrationDeadline.isBefore(startDate)){msg(context,'رجسٹریشن کی آخری تاریخ کمیٹی شروع ہونے کی تاریخ سے پہلے رکھیں');return;}
  setState(()=>busy=true);
  try {
   final uid=auth.currentUser!.uid;
   final assignedAdmin=isOwner&&adminUid.text.trim().isNotEmpty?adminUid.text.trim():uid;
   final data={'name':name.text.trim(),'frequencyType':frequency,'intervalDays':days,'installmentAmount':a,'monthlyAmount':a,'totalMembers':count,'months':count,'totalCycles':count,'details':details.text.trim(),'adminUid':assignedAdmin,'startDate':Timestamp.fromDate(startDate),'registrationDeadline':Timestamp.fromDate(registrationDeadline),'payoutIntervalCycles':1,'active':true,'status':'registration_open','createdBy':uid,'createdAt':FieldValue.serverTimestamp()};
   await db.collection('committees').add(data);
   if(saveAsTemplate&&templateName.text.trim().isNotEmpty){await db.collection('committee_templates').add({'templateName':templateName.text.trim(),'frequencyType':frequency,'intervalDays':days,'installmentAmount':a,'totalMembers':count,'details':details.text.trim(),'createdBy':uid,'createdAt':FieldValue.serverTimestamp()});}
   if(mounted){msg(context,'کمیٹی کی ترتیب محفوظ ہوگئی');Navigator.pop(context);}
  } catch(e){if(mounted)msg(context,'محفوظ نہیں ہوئی: '+e.toString());}
  if(mounted)setState(()=>busy=false);
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('نئی کمیٹی بنائیں')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('committee_templates').where('createdBy',isEqualTo:auth.currentUser!.uid).snapshots(),builder:(c,ts)=>SingleChildScrollView(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  if(ts.hasData&&ts.data!.docs.isNotEmpty) DropdownButtonFormField<String>(decoration:const InputDecoration(labelText:'محفوظ شدہ ترتیب دوبارہ استعمال کریں'),items:ts.data!.docs.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['templateName']??'Saved template'))).toList(),onChanged:(id){if(id!=null){final d=ts.data!.docs.firstWhere((x)=>x.id==id);applyTemplate(d.data());}}),
  const SizedBox(height:12),field(name,'کمیٹی کا نام'),
  DropdownButtonFormField<String>(value:frequency,decoration:const InputDecoration(labelText:'کمیٹی کی قسم'),items:const [DropdownMenuItem(value:'daily',child:Text('Daily — روزانہ')),DropdownMenuItem(value:'weekly',child:Text('Weekly — ہفتہ وار')),DropdownMenuItem(value:'monthly',child:Text('Monthly — ماہانہ')),DropdownMenuItem(value:'custom',child:Text('Custom Days — اپنی مرضی کے دن'))],onChanged:(v)=>setState(()=>frequency=v??'monthly')),
  if(frequency=='custom')field(customDays,'ہر کتنے دن بعد قسط اور کمیٹی نکلے؟',numeric:true),
  const SizedBox(height:12),field(amount,'ہر قسط کی رقم (Rs. 10 تا 200,000)',numeric:true),field(members,'کل ممبرز / کل قسطیں',numeric:true),
  Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('شیڈول کا خلاصہ',style:TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:8),Text('ہر ممبر کی قسط: Rs. '+(amount.text.isEmpty?'0':amount.text)),Text('کل ممبرز: '+(members.text.isEmpty?'0':members.text)),Text('قسط اور کمیٹی نکلنے کا وقفہ: ہر '+intervalDays.toString()+' دن بعد'),Text('ایک قرعہ / ادائیگی میں متوقع مجموعی رقم: Rs. '+((num.tryParse(amount.text)??0)*(int.tryParse(members.text)??0)).toStringAsFixed(0)),const Text('ہر مقررہ وقفے پر ایک کمیٹی نکلے گی؛ منظور شدہ ممبرز ہی شامل ہوں گے۔',style:TextStyle(color:Colors.black54))]))),
  const SizedBox(height:8),OutlinedButton.icon(onPressed:()=>chooseDate(false),icon:const Icon(Icons.calendar_month),label:Text('شروع ہونے کی تاریخ: '+startDate.day.toString()+'-'+startDate.month.toString()+'-'+startDate.year.toString())),
  OutlinedButton.icon(onPressed:()=>chooseDate(true),icon:const Icon(Icons.event_busy),label:Text('رجسٹریشن آخری تاریخ: '+registrationDeadline.day.toString()+'-'+registrationDeadline.month.toString()+'-'+registrationDeadline.year.toString())),
  field(details,'کمیٹی کی تفصیل / قواعد'),if(isOwner)field(adminUid,'مقرر کردہ Admin کا UID (خالی چھوڑیں تو خود Admin ہوں گے)'),
  SwitchListTile(value:saveAsTemplate,onChanged:(v)=>setState(()=>saveAsTemplate=v),title:const Text('اس ترتیب کو آئندہ کے لیے محفوظ کریں'),contentPadding:EdgeInsets.zero),if(saveAsTemplate)field(templateName,'محفوظ ترتیب کا نام'),
  const SizedBox(height:10),FilledButton.icon(onPressed:busy?null:save,icon:const Icon(Icons.save_rounded),label:Text(busy?'محفوظ ہو رہا ہے':'کمیٹی بنائیں')),
]))));
}


class AddPaymentPage extends StatefulWidget {const AddPaymentPage({super.key});@override State<AddPaymentPage> createState()=>_AddPaymentPageState();}
class _AddPaymentPageState extends State<AddPaymentPage>{
 final amount=TextEditingController(),month=TextEditingController(),note=TextEditingController();
 String? selectedCommittee,selectedUid; bool busy=false;
 Future<void> save() async {
  final a=num.tryParse(amount.text);
  if(selectedUid==null||selectedCommittee==null||a==null||a<=0){msg(context,'کمیٹی، منظور شدہ ممبر اور درست رقم منتخب کریں');return;}
  setState(()=>busy=true);
  try{
   final setting=await db.collection('settings').doc('app').get();
   final pct=(setting.data()?['ownerFeePercent'] as num?)??0;
   final tax=a*pct/100;
   final total=a+tax;
   final paymentId=await addDoc('payments',{'memberUid':selectedUid,'committeeId':selectedCommittee,'amount':a,'taxPercent':pct,'taxAmount':tax,'totalAmount':total,'month':month.text.trim(),'note':note.text.trim(),'status':'paid','ownerFeePercent':pct,'ownerFeeAmount':tax,'netAmount':a});
   await addDoc('fee_records',{'paymentId':paymentId,'memberUid':selectedUid,'committeeId':selectedCommittee,'grossAmount':a,'feePercent':pct,'feeAmount':tax,'netAmount':a,'totalPaid':total,'status':'pending'});
   if(mounted){msg(context,'اصل رقم: ${money(a)} • ٹیکس: ${money(tax)} • کل: ${money(total)}');Navigator.pop(context);}
  }catch(e){if(mounted)msg(context,e.toString());}
  if(mounted)setState(()=>busy=false);
 }
 @override Widget build(BuildContext c){
  final isOwner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;
  final committeeStream=isOwner?db.collection('committees').where('active',isEqualTo:true).snapshots():db.collection('committees').where('adminUid',isEqualTo:auth.currentUser!.uid).where('active',isEqualTo:true).snapshots();
  return Scaffold(appBar:AppBar(title:const Text('قسط / ادائیگی')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:committeeStream,builder:(c,cs){
   if(!cs.hasData)return const Loading();
   final committees=cs.data!.docs;
   if(committees.isEmpty)return const Center(child:Text('آپ کے لیے کوئی فعال کمیٹی موجود نہیں'));
   if(selectedCommittee==null||!committees.any((d)=>d.id==selectedCommittee)){selectedCommittee=committees.first.id;selectedUid=null;}
   return SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:[
    DropdownButtonFormField<String>(value:selectedCommittee,decoration:const InputDecoration(labelText:'کمیٹی منتخب کریں',border:OutlineInputBorder()),items:committees.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['name']??d.id))).toList(),onChanged:(v){setState((){selectedCommittee=v;selectedUid=null;});}),
    const SizedBox(height:14),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('memberships').where('committeeId',isEqualTo:selectedCommittee).snapshots(),builder:(c,ms){
     if(!ms.hasData)return const LinearProgressIndicator();
     final members=ms.data!.docs.where((d)=>d.data()['status']=='approved').toList();
     if(selectedUid!=null&&!members.any((d)=>d.data()['memberUid']==selectedUid))selectedUid=null;
     return DropdownButtonFormField<String>(value:selectedUid,decoration:const InputDecoration(labelText:'ممبر منتخب کریں',border:OutlineInputBorder()),items:members.map((d)=>DropdownMenuItem(value:d.data()['memberUid'] as String,child:Text(d.data()['memberName']??d.data()['memberUid']??''))).toList(),onChanged:(v)=>setState(()=>selectedUid=v));
    }),
    const SizedBox(height:14),field(amount,'رقم',numeric:true),field(month,'مہینہ / قسط نمبر'),field(note,'نوٹ'),
    SizedBox(width:double.infinity,child:FilledButton(onPressed:busy?null:save,child:Text(busy?'محفوظ ہو رہا ہے':'ادائیگی محفوظ کریں')))
   ]));
  }));
 }
}


class AddExpensePage extends StatefulWidget{const AddExpensePage({super.key});@override State<AddExpensePage> createState()=>_AddExpensePageState();}
class _AddExpensePageState extends State<AddExpensePage>{
 final title=TextEditingController(),amount=TextEditingController(),note=TextEditingController();String? committeeId;bool busy=false;
 Future<void> save()async{final a=num.tryParse(amount.text);if(title.text.trim().isEmpty||committeeId==null||a==null||a<=0){msg(context,'کمیٹی، تفصیل اور درست رقم درج کریں');return;}setState(()=>busy=true);try{await addDoc('expenses',{'title':title.text.trim(),'committeeId':committeeId,'amount':a,'note':note.text.trim()});if(mounted)Navigator.pop(context);}catch(e){if(mounted)msg(context,e.toString());}if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext c){final isOwner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;final stream=isOwner?db.collection('committees').where('active',isEqualTo:true).snapshots():db.collection('committees').where('adminUid',isEqualTo:auth.currentUser!.uid).where('active',isEqualTo:true).snapshots();return Scaffold(appBar:AppBar(title:const Text('اخراجات')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:stream,builder:(c,s){if(!s.hasData)return const Loading();final docs=s.data!.docs;if(docs.isEmpty)return const Center(child:Text('آپ کے لیے کوئی فعال کمیٹی نہیں'));if(committeeId==null||!docs.any((d)=>d.id==committeeId))committeeId=docs.first.id;return formBody([DropdownButtonFormField<String>(value:committeeId,decoration:const InputDecoration(labelText:'کمیٹی منتخب کریں',border:OutlineInputBorder()),items:docs.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['name']??d.id))).toList(),onChanged:(v)=>setState(()=>committeeId=v)),field(title,'خرچ کی تفصیل'),field(amount,'رقم',numeric:true),field(note,'نوٹ'),FilledButton(onPressed:busy?null:save,child:const Text('محفوظ کریں'))]);}));}
}

class CommitteesPage extends StatelessWidget{
 final bool manager;const CommitteesPage({super.key,required this.manager});
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('کمیٹیاں')),body:StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream:db.collection('settings').doc('app').snapshots(),builder:(c,setting){final pct=(setting.data?.data()?['ownerFeePercent'] as num?)??0;return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('committees').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();if(s.data!.docs.isEmpty)return const Center(child:Text('ابھی کوئی کمیٹی نہیں'));return ListView(children:s.data!.docs.map((d){final x=d.data();final base=(x['monthlyAmount'] as num?)??0;final tax=base*pct/100;return Card(child:ListTile(title:Text(x['name']??''),subtitle:Text(money(base)+' ماہانہ • '+(x['months']??0).toString()+' ماہ\nاضافی ٹیکس: '+pct.toStringAsFixed(1)+'% ('+money(tax)+') • کل: '+money(base+tax)+'\nادائیگی طریقے:\n'+(x['paymentMethods']??'ابھی درج نہیں')+'\nID: '+d.id)));}).toList());});}));}

class OwnerUsersPage extends StatelessWidget{final bool owner;const OwnerUsersPage({super.key,required this.owner});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('ممبرز اور Admin')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').snapshots(),builder:(c,s){if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d){final x=d.data();final role=x['role']??'member';return Card(child:ExpansionTile(title:Text(x['name']??x['email']??d.id),subtitle:Text('${x['email']??''} • $role'),trailing:owner&&role!='owner'?PopupMenuButton<String>(onSelected:(v)async{await d.reference.update({'role':v});},itemBuilder:(_)=>const [PopupMenuItem(value:'admin',child:Text('Admin بنائیں')),PopupMenuItem(value:'member',child:Text('Member بنائیں'))]):null,children:[Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('UID: ${d.id}'),const SizedBox(height:8),const Text('CNIC فرنٹ',style:TextStyle(fontWeight:FontWeight.bold)),cnicPreview(x['cnic_front_base64']),const SizedBox(height:12),const Text('CNIC بیک',style:TextStyle(fontWeight:FontWeight.bold)),cnicPreview(x['cnic_back_base64'])]))]));}).toList());}));}
Widget cnicPreview(dynamic value){if(value is! String||value.isEmpty)return const Text('تصویر ابھی جمع نہیں ہوئی');try{return ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.memory(base64Decode(value),height:150,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('تصویر نہیں کھل سکی')));}catch(_){return const Text('تصویر نہیں کھل سکی');}}


class DrawPage extends StatefulWidget {
  const DrawPage({super.key});
  @override State<DrawPage> createState() => _DrawPageState();
}
class _DrawPageState extends State<DrawPage> {
  String? selectedCommittee;
  bool drawing=false;
  Future<void> drawWinner() async {
    if(selectedCommittee==null) { msg(context,'پہلے کمیٹی منتخب کریں'); return; }
    setState(()=>drawing=true);
    try {
      final members=await db.collection('memberships')
        .where('committeeId',isEqualTo:selectedCommittee).get();
      final eligible=<Map<String,dynamic>>[];
      for(final m in members.docs) {
        final data=m.data();
        if(data['status']!='approved') continue;
        final uid=data['memberUid'] as String?;
        if(uid!=null && data['memberActive']==true) {
          eligible.add({'uid':uid,'name':data['memberName']??uid});
        }
      }
      if(eligible.isEmpty) { if(mounted) msg(context,'اس کمیٹی میں کوئی منظور شدہ فعال ممبر نہیں'); return; }
      final winner=eligible[Random().nextInt(eligible.length)];
      await addDoc('draws',{'committeeId':selectedCommittee,'winnerUid':winner['uid'],'winnerName':winner['name'],'eligibleCount':eligible.length,'drawnAt':FieldValue.serverTimestamp()});
      if(mounted) showDialog(context:context,builder:(_)=>AlertDialog(title:const Text('قرعہ کا نتیجہ'),content:Text('مبارک ہو!\n${winner['name']}')));
    } catch(e) { if(mounted) msg(context,e.toString()); }
    finally { if(mounted) setState(()=>drawing=false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar:AppBar(title:const Text('کمیٹی کی قرعہ اندازی')),
    body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
      stream:((auth.currentUser?.email??'').toLowerCase()==ownerEmail?db.collection('committees').where('active',isEqualTo:true):db.collection('committees').where('adminUid',isEqualTo:auth.currentUser!.uid).where('active',isEqualTo:true)).snapshots(),
      builder:(context,snapshot) {
        if(!snapshot.hasData) return const Loading();
        final committees=snapshot.data!.docs;
        if(committees.isEmpty) return const Center(child:Text('ابھی کوئی کمیٹی موجود نہیں'));
        selectedCommittee ??= committees.first.id;
        if(!committees.any((d)=>d.id==selectedCommittee)) selectedCommittee=committees.first.id;
        return Padding(padding:const EdgeInsets.all(20),child:Column(children:[
          DropdownButtonFormField<String>(
            value:selectedCommittee,
            decoration:const InputDecoration(labelText:'کمیٹی منتخب کریں',border:OutlineInputBorder()),
            items:committees.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['name']??d.id))).toList(),
            onChanged:(v)=>setState(()=>selectedCommittee=v),
          ),
          const SizedBox(height:20),
          FilledButton.icon(onPressed:drawing?null:drawWinner,icon:const Icon(Icons.casino),label:Text(drawing?'قرعہ نکالا جا رہا ہے':'قرعہ نکالیں')),
          const SizedBox(height:12),
          const Text('صرف اس کمیٹی کے منظور شدہ اور فعال ممبرز قرعہ اندازی میں شامل ہوں گے۔')
        ]));
      },
    ),
  );
}

class ReportsPage extends StatelessWidget{const ReportsPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('مالی رپورٹس')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').snapshots(),builder:(c,p){return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('expenses').snapshots(),builder:(c,e){if(!p.hasData||!e.hasData)return const Loading();final income=p.data!.docs.fold<num>(0,(a,d)=>a+((d.data()['totalAmount'] as num?)??(d.data()['amount'] as num?)??0));final out=e.data!.docs.fold<num>(0,(a,d)=>a+((d.data()['amount'] as num?)??0));return ListView(padding:const EdgeInsets.all(16),children:[statCard('کل وصولی',money(income),Icons.arrow_downward),statCard('کل اخراجات',money(out),Icons.arrow_upward),statCard('باقی رقم',money(income-out),Icons.account_balance_wallet),Text('ادائیگیاں: ${p.data!.docs.length} • اخراجات: ${e.data!.docs.length}')]);});}));}

class SubmitPaymentPage extends StatefulWidget{const SubmitPaymentPage({super.key});@override State<SubmitPaymentPage> createState()=>_SubmitPaymentPageState();}
class _SubmitPaymentPageState extends State<SubmitPaymentPage>{
 final amount=TextEditingController(),month=TextEditingController(),method=TextEditingController(),txn=TextEditingController();String? committeeId;String? paymentScreenshotBase64;bool busy=false;
  Future<void> pickPaymentScreenshot()async{try{final image=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:45,maxWidth:900,maxHeight:900);if(image==null)return;final bytes=await image.readAsBytes();if(bytes.length>250*1024){if(mounted)msg(context,'Screenshot کا سائز 250 KB سے کم رکھیں');return;}setState(()=>paymentScreenshotBase64=base64Encode(bytes));}catch(e){if(mounted)msg(context,'Screenshot منتخب نہیں ہوا: $e');}}
 @override void dispose(){amount.dispose();month.dispose();method.dispose();txn.dispose();super.dispose();}
 Future<void> submit()async{final a=num.tryParse(amount.text);if(committeeId==null||a==null||a<=0||method.text.trim().isEmpty||paymentScreenshotBase64==null){msg(context,'کمیٹی، رقم، ادائیگی کا طریقہ اور Screenshot لازمی ہیں');return;}setState(()=>busy=true);try{final st=await db.collection('settings').doc('app').get();final p=(st.data()?['ownerFeePercent'] as num?)??0;final tax=a*p/100;await addDoc('payments',{'committeeId':committeeId,'memberUid':auth.currentUser!.uid,'memberEmail':auth.currentUser!.email??'','amount':a,'taxPercent':p,'taxAmount':tax,'totalAmount':a+tax,'month':month.text.trim(),'method':method.text.trim(),'transactionRef':txn.text.trim(),'paymentScreenshotBase64':paymentScreenshotBase64,'status':'pending'});if(mounted){msg(context,'ادائیگی کی درخواست بھیج دی گئی۔ کل رقم: ${money(a+tax)}');Navigator.pop(context);}}catch(e){if(mounted)msg(context,'ادائیگی جمع نہیں ہوئی: $e');}if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('ادائیگی جمع کروائیں')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('memberships').where('memberUid',isEqualTo:auth.currentUser!.uid).where('status',isEqualTo:'approved').snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();final ids=s.data!.docs.map((d)=>d.data()['committeeId'] as String).toSet().toList();if(ids.isEmpty)return const Center(child:Text('پہلے کمیٹی میں منظور شدہ ممبر بنیں'));return FutureBuilder<List<DocumentSnapshot<Map<String,dynamic>>>>(future:Future.wait(ids.map((id)=>db.collection('committees').doc(id).get())),builder:(c,cs){if(!cs.hasData)return const Loading();final docs=cs.data!.where((d)=>d.exists&&d.data()?['active']==true).toList();if(docs.isEmpty)return const Center(child:Text('کوئی فعال کمیٹی نہیں'));if(committeeId==null||!docs.any((d)=>d.id==committeeId))committeeId=docs.first.id;final data=docs.firstWhere((d)=>d.id==committeeId).data()??{};return ListView(padding:const EdgeInsets.all(16),children:[DropdownButtonFormField<String>(value:committeeId,decoration:const InputDecoration(labelText:'کمیٹی',border:OutlineInputBorder()),items:docs.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()?['name']??d.id))).toList(),onChanged:(v)=>setState(()=>committeeId=v)),const SizedBox(height:12),Text('Admin کے ادائیگی طریقے:\n${data['paymentMethods']??'Admin نے تفصیلات شامل نہیں کیں'}'),field(amount,'اصل رقم',numeric:true),field(month,'مہینہ / قسط نمبر'),field(method,'Bank / EasyPaisa / JazzCash'),field(txn,'Transaction ID / رسید نمبر'),OutlinedButton.icon(onPressed:busy?null:pickPaymentScreenshot,icon:const Icon(Icons.image_outlined),label:Text(paymentScreenshotBase64==null?'Payment Screenshot لازمی اپ لوڈ کریں':'Screenshot منتخب ہوگیا ✓')),if(paymentScreenshotBase64!=null)Padding(padding:const EdgeInsets.symmetric(vertical:8),child:cnicPreview(paymentScreenshotBase64)),FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future:db.collection('settings').doc('app').get(),builder:(c,fs){final p=(fs.data?.data()?['ownerFeePercent'] as num?)??0;final n=num.tryParse(amount.text)??0;return Text('اضافی ٹیکس ${p.toStringAsFixed(1)}% • کل رقم ${money(n+n*p/100)}');}),FilledButton(onPressed:busy?null:submit,child:Text(busy?'جمع ہو رہا ہے':'Admin کو بھیجیں'))]);});}));
 }
class PaymentApprovalsPage extends StatelessWidget{const PaymentApprovalsPage({super.key});
 Future<List<QueryDocumentSnapshot<Map<String,dynamic>>>> load()async{final uid=auth.currentUser!.uid;final owner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;final cms=owner?await db.collection('committees').get():await db.collection('committees').where('adminUid',isEqualTo:uid).get();final out=<QueryDocumentSnapshot<Map<String,dynamic>>>[];for(final cm in cms.docs){final q=await db.collection('payments').where('committeeId',isEqualTo:cm.id).where('status',isEqualTo:'pending').get();out.addAll(q.docs);}return out;}
 Future<void> decide(BuildContext c,QueryDocumentSnapshot<Map<String,dynamic>> d,String status)async{try{final x=d.data();await d.reference.update({'status':status,'reviewedBy':auth.currentUser!.uid,'reviewedAt':FieldValue.serverTimestamp()});if(status=='accepted'){await db.collection('fee_records').doc(d.id).set({'paymentId':d.id,'memberUid':x['memberUid'],'committeeId':x['committeeId'],'grossAmount':x['amount'],'feePercent':x['taxPercent']??0,'feeAmount':x['taxAmount']??0,'netAmount':x['amount'],'totalPaid':x['totalAmount'],'status':'pending','createdAt':FieldValue.serverTimestamp(),'createdBy':auth.currentUser!.uid});}msg(c,status=='accepted'?'ادائیگی قبول ہوگئی':'ادائیگی مسترد ہوگئی');}catch(e){msg(c,'اپڈیٹ ناکام: $e');}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Pending ادائیگیاں')),body:FutureBuilder<List<QueryDocumentSnapshot<Map<String,dynamic>>>>(future:load(),builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();if(s.data!.isEmpty)return const Center(child:Text('کوئی Pending ادائیگی نہیں'));return ListView(children:s.data!.map((d){final x=d.data();return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('ممبر: ${x['memberEmail']??x['memberUid']}'),Text('اصل: ${money(x['amount'])} • ٹیکس: ${money(x['taxAmount']??0)} • کل: ${money(x['totalAmount']??x['amount'])}'),Text('طریقہ: ${x['method']??''} • Txn: ${x['transactionRef']??''}'),Text('قسط: ${x['month']??''}'),const SizedBox(height:8),const Text('Payment Screenshot',style:TextStyle(fontWeight:FontWeight.bold)),cnicPreview(x['paymentScreenshotBase64']),Row(children:[Expanded(child:FilledButton(onPressed:()=>decide(c,d,'accepted'),child:const Text('Accept'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:()=>decide(c,d,'rejected'),child:const Text('Reject')))])])));}).toList());}));}
class MyPaymentsPage extends StatelessWidget {
 const MyPaymentsPage({super.key});
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('میری ادائیگیوں کی صورتحال')),body:ListView(padding:const EdgeInsets.all(14),children:[
  const Text('قسطوں کا شیڈول',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900)),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('memberships').where('memberUid',isEqualTo:auth.currentUser!.uid).where('status',isEqualTo:'approved').snapshots(),builder:(c,ms){if(!ms.hasData)return const Loading();if(ms.data!.docs.isEmpty)return const Text('ابھی کسی کمیٹی میں منظوری نہیں ہوئی');return Column(children:ms.data!.docs.map((m)=>MemberCommitteeTimeline(committeeId:m.data()['committeeId'],memberUid:auth.currentUser!.uid)).toList());}),
  const Divider(height:28),const Text('ادائیگیوں کی رسیدیں',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),
  StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').where('memberUid',isEqualTo:auth.currentUser!.uid).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();final docs=s.data!.docs;if(docs.isEmpty)return const Text('ابھی کوئی ادائیگی نہیں');return Column(children:docs.map((d){final x=d.data();final st=(x['status']??'pending').toString();final col=st=='accepted'||st=='paid'?Colors.green:st=='rejected'?Colors.red:Colors.orange;return Card(child:ListTile(title:Text('کل رقم: '+money(x['totalAmount']??x['amount'])),subtitle:Text('اصل: '+money(x['amount'])+' • ٹیکس: '+money(x['taxAmount']??0)+' • '+(x['month']??'').toString()),trailing:Text(st.toUpperCase(),style:TextStyle(color:col,fontWeight:FontWeight.bold))));}).toList());}),
 ]));
}
class MemberCommitteeTimeline extends StatelessWidget {
 final String committeeId,memberUid;
 const MemberCommitteeTimeline({super.key,required this.committeeId,required this.memberUid});
 @override Widget build(BuildContext c)=>FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(future:db.collection('committees').doc(committeeId).get(),builder:(c,cs){
  if(!cs.hasData||!cs.data!.exists)return const SizedBox.shrink();
  final cm=cs.data!.data()??{};final cycles=((cm['totalCycles']??cm['totalMembers']??cm['months']??1) as num).toInt().clamp(1,60).toInt();
  return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').where('committeeId',isEqualTo:committeeId).where('memberUid',isEqualTo:memberUid).snapshots(),builder:(c,ps){
   if(!ps.hasData)return const LinearProgressIndicator();final paid=<int>{},pending=<int>{};var sequential=0;
   for(final p in ps.data!.docs){final x=p.data();final raw=(x['month']??'').toString();final match=RegExp(r'\d+').firstMatch(raw);final n=match==null?null:int.tryParse(match.group(0)!);final idx=n!=null&&n>=1&&n<=cycles?n:++sequential;final status=(x['status']??'pending').toString();if(status=='accepted'||status=='paid')paid.add(idx);else if(status=='pending')pending.add(idx);}
   final freq=(cm['frequencyType']??'monthly').toString();final days=(cm['intervalDays']??30).toString();
   return Card(margin:const EdgeInsets.only(bottom:12),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(cm['name']??'کمیٹی',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),
    Text(money(cm['installmentAmount']??cm['monthlyAmount'])+' فی قسط • '+paid.length.toString()+'/'+cycles.toString()+' ادا شدہ • '+(freq=='daily'?'روزانہ':freq=='weekly'?'ہفتہ وار':freq=='monthly'?'ماہانہ':'ہر '+days+' دن')),
    const SizedBox(height:14),SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:List.generate(cycles,(i){final n=i+1;final isPaid=paid.contains(n),isPending=pending.contains(n);final color=isPaid?Colors.green:isPending?Colors.orange:const Color(0xFFB9B5C5);return Row(children:[Column(children:[Container(width:29,height:29,decoration:BoxDecoration(shape:BoxShape.circle,color:isPaid?Colors.green:isPending?Colors.orange:Colors.white,border:Border.all(color:color,width:2)),child:Icon(isPaid?Icons.check_rounded:isPending?Icons.more_horiz_rounded:Icons.circle_outlined,size:15,color:isPaid||isPending?Colors.white:color)),const SizedBox(height:4),Text(n.toString(),style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700))]),if(n<cycles)Container(width:18,height:2,color:isPaid?Colors.green:const Color(0xFFD8D5E0),margin:const EdgeInsets.only(bottom:17))]);}))),
    const SizedBox(height:6),const Text('سبز: ادا شدہ • نارنجی: تصدیق زیرِ انتظار • خالی: بقایا',style:TextStyle(fontSize:11,color:Colors.black54)),
   ])));
  });
 });
}

class CnicPage extends StatefulWidget{const CnicPage({super.key});@override State<CnicPage> createState()=>_CnicPageState();}
class _CnicPageState extends State<CnicPage>{
 Future<void> upload(String side)async{try{final image=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:25,maxWidth:550,maxHeight:550);if(image==null)return;final uid=auth.currentUser!.uid;final bytes=await image.readAsBytes();if(bytes.length>250*1024){if(mounted)msg(context,'تصویر کا سائز زیادہ ہے، براہِ کرم چھوٹی تصویر منتخب کریں');return;}final ref=db.collection('users').doc(uid);final current=(await ref.get()).data()??{};final complete=(current['cnic_${side=='front'?'back':'front'}_base64'] is String)||((side=='front'&&current['cnic_back_base64'] is String)||(side=='back'&&current['cnic_front_base64'] is String));await ref.set({'cnic_${side}_base64':base64Encode(bytes),'cnic_${side}_mime':'image/jpeg',if(complete)'cnicVerificationStatus':'pending'},SetOptions(merge:true));if(mounted)msg(context,'CNIC تصویر محفوظ ہوگئی');}catch(e){if(mounted)msg(context,'Upload error: $e');}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('CNIC تصاویر')),body:Padding(padding:const EdgeInsets.all(20),child:Column(children:[const Text('شناختی کارڈ کی واضح تصویر منتخب کریں۔ تصویر خودکار طور پر چھوٹی کرکے مفت Firestore میں محفوظ ہوگی۔'),const SizedBox(height:20),FilledButton.icon(onPressed:()=>upload('front'),icon:const Icon(Icons.upload),label:const Text('CNIC Front اپ لوڈ کریں')),const SizedBox(height:12),FilledButton.icon(onPressed:()=>upload('back'),icon:const Icon(Icons.upload),label:const Text('CNIC Back اپ لوڈ کریں'))])));
}



class CnicVerificationRequestsPage extends StatelessWidget {
 const CnicVerificationRequestsPage({super.key});
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('CNIC Verification Requests')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').snapshots(),builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();final docs=s.data!.docs.where((d){final x=d.data();return x['cnic_front_base64'] is String&&x['cnic_back_base64'] is String&&x['cnicVerificationStatus']!='approved';}).toList();if(docs.isEmpty)return const Center(child:Text('کوئی Verification درخواست موجود نہیں'));return ListView(children:docs.map((d){final x=d.data();return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(x['email']??d.id,style:const TextStyle(fontWeight:FontWeight.bold)),Text('موجودہ حیثیت: ${x['cnicVerificationStatus']??'pending'}'),const Text('CNIC Front'),cnicPreview(x['cnic_front_base64']),const Text('CNIC Back'),cnicPreview(x['cnic_back_base64']),Row(children:[Expanded(child:FilledButton(onPressed:()async{try{await d.reference.update({'cnicVerificationStatus':'approved','cnicVerifiedBy':auth.currentUser!.uid,'cnicVerifiedAt':FieldValue.serverTimestamp()});msg(c,'CNIC Verification منظور ہوگئی');}catch(e){msg(c,e.toString());}},child:const Text('Approve'))),const SizedBox(width:8),Expanded(child:OutlinedButton(onPressed:()async{try{await d.reference.update({'cnicVerificationStatus':'rejected','cnicVerifiedBy':auth.currentUser!.uid,'cnicVerifiedAt':FieldValue.serverTimestamp()});msg(c,'CNIC Verification مسترد ہوگئی');}catch(e){msg(c,e.toString());}},child:const Text('Reject')))])])));}).toList());}));
 }
}

class MembershipRequestsPage extends StatelessWidget {
 const MembershipRequestsPage({super.key});
 Future<List<QueryDocumentSnapshot<Map<String,dynamic>>>> loadPending()async{
  final uid=auth.currentUser!.uid;final owner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;
  if(owner)return (await db.collection('memberships').where('status',isEqualTo:'pending').get()).docs;
  final committees=await db.collection('committees').where('adminUid',isEqualTo:uid).get();
  final result=<QueryDocumentSnapshot<Map<String,dynamic>>>[];
  for(final committee in committees.docs){final q=await db.collection('memberships').where('committeeId',isEqualTo:committee.id).where('status',isEqualTo:'pending').get();result.addAll(q.docs);}
  return result;
 }
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('شمولیت کی درخواستیں')),body:FutureBuilder<List<QueryDocumentSnapshot<Map<String,dynamic>>>>(future:loadPending(),builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();final docs=s.data!;if(docs.isEmpty)return const Center(child:Text('کوئی نئی درخواست نہیں'));return ListView(children:docs.map((d){final x=d.data();return Card(child:ListTile(title:Text('Member: '+(x['memberName']??x['memberUid']??'')),subtitle:Text('Committee ID: '+(x['committeeId']??'')),trailing:Wrap(children:[IconButton(onPressed:()async{try{await d.reference.update({'status':'approved','approvedBy':auth.currentUser!.uid,'approvedAt':FieldValue.serverTimestamp()});msg(c,'درخواست منظور ہوگئی');}catch(e){msg(c,e.toString());}},icon:const Icon(Icons.check_circle,color:Colors.green)),IconButton(onPressed:()async{try{await d.reference.update({'status':'rejected','reviewedBy':auth.currentUser!.uid});}catch(e){msg(c,e.toString());}},icon:const Icon(Icons.cancel,color:Colors.red))])));}).toList());}));
}

class OwnerFeeSettingsPage extends StatefulWidget { const OwnerFeeSettingsPage({super.key}); @override State<OwnerFeeSettingsPage> createState()=>_OwnerFeeSettingsPageState(); }
class _OwnerFeeSettingsPageState extends State<OwnerFeeSettingsPage> {
 final c=TextEditingController(); bool loading=true,busy=false;
 @override void initState(){super.initState();db.collection('settings').doc('app').get().then((d){c.text='${d.data()?['ownerFeePercent']??0}';if(mounted)setState(()=>loading=false);}).catchError((e){if(mounted)setState(()=>loading=false);});}
 Future<void> save()async{final p=num.tryParse(c.text);if(p==null||p<0||p>100){msg(context,'فیس 0 سے 100 فیصد کے درمیان درج کریں');return;}setState(()=>busy=true);try{await db.collection('settings').doc('app').set({'ownerFeePercent':p,'updatedAt':FieldValue.serverTimestamp(),'updatedBy':auth.currentUser!.uid},SetOptions(merge:true));if(mounted)msg(context,'Owner فیس محفوظ ہوگئی');}catch(e){if(mounted)msg(context,e.toString());}if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Owner فیس سیٹنگز')),body:loading?const Loading():formBody([const Text('ممبر کی اصل قسط پر Owner کا مقرر کردہ فیصد اضافی ٹیکس ہوگا؛ مثال: 100 + 10% = 110۔'),field(this.c,'اضافی ٹیکس فیصد (مثلاً 10)',numeric:true),FilledButton(onPressed:busy?null:save,child:const Text('فیس محفوظ کریں'))]));
}
class OwnerFeeRecordsPage extends StatelessWidget {const OwnerFeeRecordsPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('Owner فیس ریکارڈ')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('fee_records').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();final docs=s.data!.docs;final total=docs.fold<num>(0,(a,d)=>a+((d.data()['feeAmount'] as num?)??0));return Column(children:[Padding(padding:const EdgeInsets.all(16),child:statCard('کل Owner فیس',money(total),Icons.percent)),Expanded(child:ListView(children:docs.map((d){final x=d.data();return Card(child:ListTile(title:Text(money(x['feeAmount'])),subtitle:Text('فیصد: ${x['feePercent']}% • ممبر: ${x['memberUid']}\nکمیٹی: ${x['committeeId']} • ${x['status']}'),trailing:x['status']=='pending'?TextButton(onPressed:()async{await d.reference.update({'status':'collected','collectedAt':FieldValue.serverTimestamp()});},child:const Text('وصول')):const Icon(Icons.check_circle)));}).toList()))]);}));}
class JoinCommitteePage extends StatelessWidget {const JoinCommitteePage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('کمیٹی میں شامل ہوں')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('committees').where('active',isEqualTo:true).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text(x['name']??''),subtitle:Text('${money(x['monthlyAmount'])} ماہانہ • ${x['months']} ماہ'),trailing:FilledButton(onPressed:()async{try{final uid=auth.currentUser!.uid;final profile=(await db.collection('users').doc(uid).get()).data()??{};if(profile['cnicVerificationStatus']!='approved'||profile['cnic_front_base64'] is! String||profile['cnic_back_base64'] is! String){msg(c,'کمیٹی میں شامل ہونے سے پہلے CNIC کی دونوں تصاویر اپ لوڈ کریں اور Admin سے verification منظور کروائیں');return;}final q=await db.collection('memberships').where('memberUid',isEqualTo:uid).get();if(q.docs.any((x)=>x.data()['committeeId']==d.id)){msg(c,'آپ پہلے ہی درخواست دے چکے ہیں');return;}await db.collection('memberships').doc('${uid}_${d.id}').set({'committeeId':d.id,'memberUid':uid,'memberName':auth.currentUser!.displayName??auth.currentUser!.email??uid,'memberActive':true,'status':'pending','createdAt':FieldValue.serverTimestamp(),'createdBy':uid});msg(c,'شمولیت کی درخواست بھیج دی گئی');}catch(e){msg(c,e.toString());}},child:const Text('درخواست'))));}).toList());}));}
class AnnouncementsPage extends StatelessWidget {final bool manager;const AnnouncementsPage({super.key,required this.manager});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('اعلانات'),actions:manager?[IconButton(onPressed:()async{final t=await askText(c,'نیا اعلان');if(t==null||t.isEmpty)return;try{await addDoc('announcements',{'title':t,'body':t,'active':true});}catch(e){msg(c,e.toString());}},icon:const Icon(Icons.add))]:null),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('announcements').where('active',isEqualTo:true).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d)=>Card(child:ListTile(leading:const Icon(Icons.campaign),title:Text(d.data()['title']??''),subtitle:Text(d.data()['body']??'')))).toList());}));}
class PaymentMethodsPage extends StatefulWidget {const PaymentMethodsPage({super.key});@override State<PaymentMethodsPage> createState()=>_PaymentMethodsPageState();}
class _PaymentMethodsPageState extends State<PaymentMethodsPage>{
 final details=TextEditingController();String? committeeId;bool busy=false;
 @override void dispose(){details.dispose();super.dispose();}
 Future<void> save()async{if(committeeId==null){msg(context,'کمیٹی منتخب کریں');return;}setState(()=>busy=true);try{await db.collection('committees').doc(committeeId).update({'paymentMethods':details.text.trim(),'paymentMethodsUpdatedAt':FieldValue.serverTimestamp()});if(mounted)msg(context,'ادائیگی کی تفصیلات محفوظ ہوگئیں');}catch(e){if(mounted)msg(context,e.toString());}if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext c){final owner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;final stream=owner?db.collection('committees').where('active',isEqualTo:true).snapshots():db.collection('committees').where('adminUid',isEqualTo:auth.currentUser!.uid).where('active',isEqualTo:true).snapshots();return Scaffold(appBar:AppBar(title:const Text('بینک / ادائیگی طریقے')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:stream,builder:(c,s){if(s.hasError)return Center(child:Text(s.error.toString()));if(!s.hasData)return const Loading();final docs=s.data!.docs;if(docs.isEmpty)return const Center(child:Text('آپ کے لیے کوئی کمیٹی نہیں'));if(committeeId==null||!docs.any((d)=>d.id==committeeId)){committeeId=docs.first.id;details.text=docs.first.data()['paymentMethods']??'';}return formBody([DropdownButtonFormField<String>(value:committeeId,decoration:const InputDecoration(labelText:'کمیٹی منتخب کریں',border:OutlineInputBorder()),items:docs.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()['name']??d.id))).toList(),onChanged:(v){setState((){committeeId=v;final d=docs.firstWhere((x)=>x.id==v);details.text=d.data()['paymentMethods']??'';});}),const SizedBox(height:12),const Text('ہر طریقہ الگ لائن میں لکھیں: Bank, Account Title, IBAN/Account Number, EasyPaisa یا JazzCash نمبر۔'),const SizedBox(height:12),TextField(controller:details,minLines:6,maxLines:12,decoration:const InputDecoration(labelText:'ادائیگی کی تفصیلات',border:OutlineInputBorder())),const SizedBox(height:12),FilledButton(onPressed:busy?null:save,child:Text(busy?'محفوظ ہو رہا ہے':'تفصیلات محفوظ کریں'))]);}));}
}

class ChatPage extends StatefulWidget {const ChatPage({super.key});@override State<ChatPage> createState()=>_ChatPageState();}
class _ChatPageState extends State<ChatPage>{
 final c=TextEditingController();String? committeeId;bool sending=false;
 Future<List<DocumentSnapshot<Map<String,dynamic>>>> loadCommittees()async{
  final uid=auth.currentUser!.uid;final owner=(auth.currentUser?.email??'').toLowerCase()==ownerEmail;
  if(owner)return (await db.collection('committees').where('active',isEqualTo:true).get()).docs;
  final profile=await db.collection('users').doc(uid).get();
  if(profile.data()?['role']=='admin')return (await db.collection('committees').where('adminUid',isEqualTo:uid).where('active',isEqualTo:true).get()).docs;
  final memberships=await db.collection('memberships').where('memberUid',isEqualTo:uid).where('status',isEqualTo:'approved').get();
  final docs=<DocumentSnapshot<Map<String,dynamic>>>[];
  for(final m in memberships.docs){final d=await db.collection('committees').doc(m.data()['committeeId']).get();if(d.exists&&d.data()?['active']==true)docs.add(d);}
  return docs;
 }
 Future<void> send()async{final t=c.text.trim();if(t.isEmpty||committeeId==null)return;setState(()=>sending=true);try{await addDoc('messages',{'committeeId':committeeId,'text':t,'senderUid':auth.currentUser!.uid,'senderEmail':auth.currentUser!.email??''});c.clear();}catch(e){if(mounted)msg(context,e.toString());}if(mounted)setState(()=>sending=false);}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('کمیٹی کے حساب سے چیٹ')),body:FutureBuilder<List<DocumentSnapshot<Map<String,dynamic>>>>(future:loadCommittees(),builder:(context,cs){if(cs.hasError)return Center(child:Text(cs.error.toString()));if(!cs.hasData)return const Loading();final docs=cs.data!;if(docs.isEmpty)return const Center(child:Text('آپ کسی فعال کمیٹی کے منظور شدہ ممبر نہیں ہیں'));if(committeeId==null||!docs.any((d)=>d.id==committeeId))committeeId=docs.first.id;return Column(children:[Padding(padding:const EdgeInsets.all(12),child:DropdownButtonFormField<String>(value:committeeId,decoration:const InputDecoration(labelText:'کمیٹی منتخب کریں',border:OutlineInputBorder()),items:docs.map((d)=>DropdownMenuItem(value:d.id,child:Text(d.data()?['name']??d.id))).toList(),onChanged:(v)=>setState(()=>committeeId=v))),Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('messages').where('committeeId',isEqualTo:committeeId).orderBy('createdAt').limit(200).snapshots(),builder:(context,s){if(s.hasError)return Center(child:Padding(padding:const EdgeInsets.all(20),child:Text('چیٹ لوڈ نہیں ہوئی: '+s.error.toString())));if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d){final x=d.data();return ListTile(title:Text(x['text']??''),subtitle:Text(x['senderEmail']??''));}).toList());})),Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:TextField(controller:c,decoration:const InputDecoration(hintText:'اس کمیٹی کو پیغام لکھیں',border:OutlineInputBorder()))),IconButton(onPressed:sending?null:send,icon:const Icon(Icons.send))]))]);}));
 }
Widget field(TextEditingController c,String label,{bool numeric=false})=>Padding(padding:const EdgeInsets.only(bottom:14),child:TextField(controller:c,keyboardType:numeric?TextInputType.number:TextInputType.text,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder())));
Widget formBody(List<Widget> children)=>SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:children));
