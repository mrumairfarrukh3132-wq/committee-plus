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
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF125D50))),
    home: const AuthGate(),
  );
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
class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false, signup = false;
  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.length < 6) {
      msg(context, 'Email اور کم از کم 6 حروف کا Password درج کریں'); return;
    }
    setState(() => busy = true);
    try {
      if (signup) {
        final c = await auth.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
        await _ensureProfile(c.user!);
      } else {
        await auth.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      }
    } on FirebaseAuthException catch (e) { if (mounted) msg(context, e.message ?? e.code); }
    catch (e) { if (mounted) msg(context, e.toString()); }
    if (mounted) setState(() => busy = false);
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
      children: [
        const Icon(Icons.groups_rounded, size: 82, color: Color(0xFF125D50)),
        const SizedBox(height: 12), const Text('Committee Plus', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text('کمیٹی کا مکمل حساب، ایک جگہ'),
        const SizedBox(height: 28),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText:'Email', border:OutlineInputBorder(), prefixIcon:Icon(Icons.email))),
        const SizedBox(height: 14),
        TextField(controller: password, obscureText:true, decoration: const InputDecoration(labelText:'Password', border:OutlineInputBorder(), prefixIcon:Icon(Icons.lock))),
        const SizedBox(height: 20),
        SizedBox(width:double.infinity, child: FilledButton(onPressed:busy?null:submit, child:Text(busy?'Please wait':signup?'Create account':'Login'))),
        TextButton(onPressed:()=>setState(()=>signup=!signup), child:Text(signup?'پہلے سے اکاؤنٹ ہے؟ Login':'نیا اکاؤنٹ بنائیں')),
        const SizedBox(height:8), const Text('Owner account: $ownerEmail', style:TextStyle(fontSize:12)),
      ],
    ))),
  );
}

void msg(BuildContext c, String s) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(s)));
String money(dynamic v) => 'Rs. ${(v is num ? v : 0).toStringAsFixed(0)}';
Future<void> addDoc(String collection, Map<String,dynamic> data) async {
  await db.collection(collection).add({...data, 'createdAt':FieldValue.serverTimestamp(), 'createdBy':auth.currentUser!.uid});
}
Future<String?> askText(BuildContext context, String title, {String hint=''}) async {
  final c=TextEditingController();
  return showDialog<String>(context:context, builder:(ctx)=>AlertDialog(
    title:Text(title), content:TextField(controller:c, decoration:InputDecoration(hintText:hint)),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx), child:const Text('Cancel')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()), child:const Text('Save'))]));
}

class HomePage extends StatelessWidget {
  final User user;
  const HomePage({super.key, required this.user});
  @override
  Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:db.collection('users').doc(user.uid).snapshots(),
    builder:(context,s) {
      if (!s.hasData) return const Loading();
      final profile=s.data!.data() ?? {};
      final role=profile['role'] ?? 'member';
      final owner=role=='owner', manager=owner||role=='admin';
      return Scaffold(
        appBar:AppBar(title:const Text('Committee Plus'), actions:[IconButton(onPressed:()=>auth.signOut(),icon:const Icon(Icons.logout))]),
        body:ListView(padding:const EdgeInsets.all(16), children:[
          Card(color:Theme.of(context).colorScheme.primaryContainer, child:Padding(padding:const EdgeInsets.all(18), child:Column(crossAxisAlignment:CrossAxisAlignment.start, children:[
            Text('السلام علیکم، ${profile['name']??'Member'}', style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
            Text('${role.toString().toUpperCase()} • ${user.email??''}'),
          ]))),
          const SizedBox(height:8),
          StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('committees').snapshots(),builder:(c,cs){
            final committees=cs.data?.docs??[];
            return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').snapshots(),builder:(c,ps){
              final payments=ps.data?.docs??[];
              final total=payments.fold<num>(0,(a,d)=>a+((d.data()['amount'] as num?)??0));
              return Row(children:[
                Expanded(child:statCard('کمیٹیاں','${committees.length}',Icons.groups)),
                Expanded(child:statCard('وصول شدہ رقم',money(total),Icons.payments)),
              ]);
            });
          }),
          const SizedBox(height:8),
          if(manager) ...[
            actionTile(context,'نئی کمیٹی بنائیں',Icons.add_business,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AddCommitteePage()))),
            actionTile(context,'قسط / ادائیگی درج کریں',Icons.add_card,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AddPaymentPage()))),
            actionTile(context,'اخراجات درج کریں',Icons.money_off,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const AddExpensePage()))),
            actionTile(context,'ممبرز اور Admin مینج کریں',Icons.manage_accounts,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>OwnerUsersPage(owner:owner)))),
            actionTile(context,'قرعہ اندازی',Icons.casino,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const DrawPage()))),
            actionTile(context,'رپورٹس',Icons.analytics,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const ReportsPage()))),
          ] else ...[
            actionTile(context,'میری معلومات / CNIC تصاویر',Icons.badge,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const CnicPage()))),
            actionTile(context,'میری ادائیگیاں',Icons.receipt_long,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const MyPaymentsPage()))),
          ],
          actionTile(context,'کمیٹیوں کی فہرست',Icons.list_alt,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const CommitteesPage(manager:false)))),
        ]),
      );
    });
}
Widget statCard(String title,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[Icon(icon),const SizedBox(height:6),Text(value,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:17)),Text(title,style:const TextStyle(fontSize:12))])));
Widget actionTile(BuildContext c,String title,IconData icon,VoidCallback fn)=>Card(child:ListTile(leading:Icon(icon),title:Text(title),trailing:const Icon(Icons.chevron_right),onTap:fn));

class AddCommitteePage extends StatefulWidget { const AddCommitteePage({super.key}); @override State<AddCommitteePage> createState()=>_AddCommitteePageState(); }
class _AddCommitteePageState extends State<AddCommitteePage>{
 final name=TextEditingController(), amount=TextEditingController(), months=TextEditingController(), details=TextEditingController(); bool busy=false;
 Future<void> save() async {final a=num.tryParse(amount.text), m=int.tryParse(months.text); if(name.text.trim().isEmpty||a==null||m==null||a<=0||m<=0){msg(context,'درست معلومات درج کریں');return;} setState(()=>busy=true); try{await addDoc('committees',{'name':name.text.trim(),'monthlyAmount':a,'months':m,'details':details.text.trim(),'active':true}); if(mounted){msg(context,'کمیٹی بن گئی');Navigator.pop(context);}}catch(e){msg(context,e.toString());} if(mounted)setState(()=>busy=false);}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('نئی کمیٹی')),body:formBody([
 field(name,'کمیٹی کا نام'),field(amount,'ماہانہ قسط',numeric:true),field(months,'کل ماہ / ممبرز',numeric:true),field(details,'تفصیل'),
 FilledButton(onPressed:busy?null:save,child:const Text('کمیٹی محفوظ کریں'))]));
}

class AddPaymentPage extends StatefulWidget {const AddPaymentPage({super.key});@override State<AddPaymentPage> createState()=>_AddPaymentPageState();}
class _AddPaymentPageState extends State<AddPaymentPage>{
 final uid=TextEditingController(), committee=TextEditingController(), amount=TextEditingController(), month=TextEditingController(), note=TextEditingController();
 Future<void> save() async {final a=num.tryParse(amount.text);if(uid.text.trim().isEmpty||a==null||a<=0){msg(context,'Member UID اور رقم درج کریں');return;}try{await addDoc('payments',{'memberUid':uid.text.trim(),'committeeId':committee.text.trim(),'amount':a,'month':month.text.trim(),'note':note.text.trim(),'status':'paid'});if(mounted){msg(context,'ادائیگی محفوظ ہوگئی');Navigator.pop(context);}}catch(e){msg(context,e.toString());}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('قسط / ادائیگی')),body:formBody([field(uid,'Member UID'),field(committee,'Committee ID'),field(amount,'رقم',numeric:true),field(month,'مہینہ / قسط نمبر'),field(note,'نوٹ'),FilledButton(onPressed:save,child:const Text('ادائیگی محفوظ کریں'))]));
}
class AddExpensePage extends StatefulWidget{const AddExpensePage({super.key});@override State<AddExpensePage> createState()=>_AddExpensePageState();}
class _AddExpensePageState extends State<AddExpensePage>{final title=TextEditingController(),amount=TextEditingController(),note=TextEditingController();Future<void> save()async{final a=num.tryParse(amount.text);if(title.text.isEmpty||a==null||a<=0){msg(context,'تفصیل اور درست رقم درج کریں');return;}try{await addDoc('expenses',{'title':title.text.trim(),'amount':a,'note':note.text.trim()});if(mounted)Navigator.pop(context);}catch(e){msg(context,e.toString());}}@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('اخراجات')),body:formBody([field(title,'خرچ کی تفصیل'),field(amount,'رقم',numeric:true),field(note,'نوٹ'),FilledButton(onPressed:save,child:const Text('محفوظ کریں'))]));}

class CommitteesPage extends StatelessWidget{final bool manager;const CommitteesPage({super.key,required this.manager});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('کمیٹیاں')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('committees').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();if(s.data!.docs.isEmpty)return const Center(child:Text('ابھی کوئی کمیٹی نہیں'));return ListView(children:s.data!.docs.map((d){final x=d.data();return Card(child:ListTile(title:Text(x['name']??''),subtitle:Text('${money(x['monthlyAmount'])} ماہانہ • ${x['months']} ماہ\nID: ${d.id}')));}).toList());}));}

class OwnerUsersPage extends StatelessWidget{final bool owner;const OwnerUsersPage({super.key,required this.owner});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('ممبرز اور Admin')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('users').snapshots(),builder:(c,s){if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d){final x=d.data();final role=x['role']??'member';return Card(child:ExpansionTile(title:Text(x['name']??x['email']??d.id),subtitle:Text('${x['email']??''} • $role'),trailing:owner&&role!='owner'?PopupMenuButton<String>(onSelected:(v)async{await d.reference.update({'role':v});},itemBuilder:(_)=>const [PopupMenuItem(value:'admin',child:Text('Admin بنائیں')),PopupMenuItem(value:'member',child:Text('Member بنائیں'))]):null,children:[Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('UID: ${d.id}'),const SizedBox(height:8),const Text('CNIC فرنٹ',style:TextStyle(fontWeight:FontWeight.bold)),cnicPreview(x['cnic_front_base64']),const SizedBox(height:12),const Text('CNIC بیک',style:TextStyle(fontWeight:FontWeight.bold)),cnicPreview(x['cnic_back_base64'])]))]));}).toList());}));}
Widget cnicPreview(dynamic value){if(value is! String||value.isEmpty)return const Text('تصویر ابھی جمع نہیں ہوئی');try{return ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.memory(base64Decode(value),height:150,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Text('تصویر نہیں کھل سکی')));}catch(_){return const Text('تصویر نہیں کھل سکی');}}

class DrawPage extends StatelessWidget {
  const DrawPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قرعہ اندازی')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: db.collection('users').where('active', isEqualTo: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Loading();
          final people = snapshot.data!.docs
              .where((doc) => doc.data()['role'] == 'member')
              .toList();
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('فعال ممبرز: ${people.length}'),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: people.isEmpty
                      ? null
                      : () {
                          final winner = people[Random().nextInt(people.length)].data();
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('قرعہ کا نتیجہ'),
                              content: Text('مبارک ہو!\n${winner['name'] ?? winner['email']}'),
                            ),
                          );
                        },
                  icon: const Icon(Icons.casino),
                  label: const Text('قرعہ نکالیں'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class ReportsPage extends StatelessWidget{const ReportsPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('مالی رپورٹس')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').snapshots(),builder:(c,p){return StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('expenses').snapshots(),builder:(c,e){if(!p.hasData||!e.hasData)return const Loading();final income=p.data!.docs.fold<num>(0,(a,d)=>a+((d.data()['amount'] as num?)??0));final out=e.data!.docs.fold<num>(0,(a,d)=>a+((d.data()['amount'] as num?)??0));return ListView(padding:const EdgeInsets.all(16),children:[statCard('کل وصولی',money(income),Icons.arrow_downward),statCard('کل اخراجات',money(out),Icons.arrow_upward),statCard('باقی رقم',money(income-out),Icons.account_balance_wallet),Text('ادائیگیاں: ${p.data!.docs.length} • اخراجات: ${e.data!.docs.length}')]);});}));}

class MyPaymentsPage extends StatelessWidget{const MyPaymentsPage({super.key});@override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('میری ادائیگیاں')),body:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('payments').where('memberUid',isEqualTo:auth.currentUser!.uid).snapshots(),builder:(c,s){if(!s.hasData)return const Loading();return ListView(children:s.data!.docs.map((d)=>ListTile(title:Text(money(d.data()['amount'])),subtitle:Text(d.data()['month']??''))).toList());}));}

class CnicPage extends StatefulWidget{const CnicPage({super.key});@override State<CnicPage> createState()=>_CnicPageState();}
class _CnicPageState extends State<CnicPage>{
 Future<void> upload(String side)async{try{final image=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:25,maxWidth:550,maxHeight:550);if(image==null)return;final uid=auth.currentUser!.uid;final bytes=await image.readAsBytes();if(bytes.length>250*1024){if(mounted)msg(context,'تصویر کا سائز زیادہ ہے، براہِ کرم چھوٹی تصویر منتخب کریں');return;}await db.collection('users').doc(uid).set({'cnic_${side}_base64':base64Encode(bytes),'cnic_${side}_mime':'image/jpeg'},SetOptions(merge:true));if(mounted)msg(context,'CNIC تصویر محفوظ ہوگئی');}catch(e){if(mounted)msg(context,'Upload error: $e');}}
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:const Text('CNIC تصاویر')),body:Padding(padding:const EdgeInsets.all(20),child:Column(children:[const Text('شناختی کارڈ کی واضح تصویر منتخب کریں۔ تصویر خودکار طور پر چھوٹی کرکے مفت Firestore میں محفوظ ہوگی۔'),const SizedBox(height:20),FilledButton.icon(onPressed:()=>upload('front'),icon:const Icon(Icons.upload),label:const Text('CNIC Front اپ لوڈ کریں')),const SizedBox(height:12),FilledButton.icon(onPressed:()=>upload('back'),icon:const Icon(Icons.upload),label:const Text('CNIC Back اپ لوڈ کریں'))])));
}

Widget field(TextEditingController c,String label,{bool numeric=false})=>Padding(padding:const EdgeInsets.only(bottom:14),child:TextField(controller:c,keyboardType:numeric?TextInputType.number:TextInputType.text,decoration:InputDecoration(labelText:label,border:const OutlineInputBorder())));
Widget formBody(List<Widget> children)=>SingleChildScrollView(padding:const EdgeInsets.all(20),child:Column(children:children));
