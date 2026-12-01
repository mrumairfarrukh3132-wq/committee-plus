
import 'package:flutter/material.dart';

void main() {
  runApp(const CommitteePlus());
}

class CommitteePlus extends StatelessWidget {
  const CommitteePlus({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Committee Plus',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1557A0),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int page = 0;

  final List<String> members = [];
  final List<String> committees = [];
  final List<String> payments = [];

  final titles = [
    'Committee Plus',
    'My Committees',
    'Members',
    'Payments',
    'My Profile',
  ];

  void addItem(List<String> list, String title) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter details',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                setState(() => list.add(controller.text.trim()));
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      dashboard(),
      itemPage('Committees', committees, Icons.groups,
          () => addItem(committees, 'New Committee')),
      itemPage('Members', members, Icons.people,
          () => addItem(members, 'Add Member')),
      itemPage('Payments', payments, Icons.payments,
          () => addItem(payments, 'Add Payment')),
      profile(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[page],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new notifications')),
              );
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: pages[page],
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (index) {
          setState(() => page = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            label: 'Committees',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Members',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'Payments',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget dashboard() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF123C78),
                Color(0xFF2678CE),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'WELCOME TO',
                style: TextStyle(color: Colors.white70),
              ),
              SizedBox(height: 8),
              Text(
                'Committee Plus',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Your money, your committee, your control.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Financial Overview',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: infoCard(
                'Committees',
                '${committees.length}',
                Icons.groups,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: infoCard(
                'Members',
                '${members.length}',
                Icons.people,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: infoCard(
                'Payments',
                '${payments.length}',
                Icons.payments,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: infoCard(
                'Status',
                'Active',
                Icons.verified_user,
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        actionTile(
          'Create New Committee',
          Icons.add_circle_outline,
          () => addItem(committees, 'New Committee'),
        ),
        actionTile(
          'Add New Member',
          Icons.person_add_alt_1,
          () => addItem(members, 'Add Member'),
        ),
        actionTile(
          'Record Payment',
          Icons.receipt_long,
          () => addItem(payments, 'Add Payment'),
        ),
      ],
    );
  }

  Widget infoCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF1756A9), size: 28),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(title, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget actionTile(String title, IconData icon, VoidCallback action) {
    return Card(
      color: Colors.white,
      elevation: 0,
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF1756A9)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: action,
      ),
    );
  }

  Widget itemPage(
    String title,
    List<String> items,
    IconData icon,
    VoidCallback action,
  ) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 65, color: Colors.blueGrey),
                  const SizedBox(height: 15),
                  Text(
                    'No $title Added Yet',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Press + to add new details.'),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(15),
              itemCount: items.length,
              itemBuilder: (context, index) => Card(
                child: ListTile(
                  leading: Icon(icon, color: Colors.blue),
                  title: Text(items[index]),
                  trailing: const Icon(Icons.check_circle_outline),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: action,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget profile() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 25),
        const CircleAvatar(
          radius: 48,
          child: Icon(Icons.person, size: 55),
        ),
        const SizedBox(height: 15),
        const Center(
          child: Text(
            'My Profile',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 25),
        const ListTile(
          leading: Icon(Icons.admin_panel_settings),
          title: Text('Account Type'),
          subtitle: Text('Not configured'),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.credit_card),
          title: Text('CNIC Information'),
          subtitle: Text('Not uploaded'),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.security),
          title: Text('Security'),
          subtitle: Text('Account security settings'),
        ),
        const Divider(),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('App Version'),
          subtitle: Text('Committee Plus 1.0.0'),
        ),
      ],
    );
  }
}
