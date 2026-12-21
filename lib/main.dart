import 'package:flutter/material.dart';\nimport 'package:firebase_core/firebase_core.dart';\nimport 'package:firebase_auth/firebase_auth.dart';

void main() async {\n  WidgetsFlutterBinding.ensureInitialized();\n  await Firebase.initializeApp();\n  runApp(const VentaEsportsApp());\n}

const bg = Color(0xFF080A12);
const panel = Color(0xFF141827);
const purple = Color(0xFF8B5CF6);
const blue = Color(0xFF38BDF8);

class VentaEsportsApp extends StatelessWidget {
  const VentaEsportsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VENTA ESPORTS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: purple, secondary: blue),
        cardColor: panel,
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selected = 0;
  final pages = const [HomePage(), TournamentPage(), WalletPage(), ProfilePage()];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: pages[selected]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101321),
        indicatorColor: purple.withOpacity(.22),
        selectedIndex: selected,
        onDestinationSelected: (i) => setState(() => selected = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Tournaments'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(gradient: const LinearGradient(colors: [purple, blue]), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.bolt, color: Colors.white)),
        const SizedBox(width: 12),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('VENTA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)), Text('ESPORTS • PLAY TO COMPETE', style: TextStyle(fontSize: 9, color: blue, letterSpacing: 1.3))]),
        const Spacer(),
        IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
      ]),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF30205D), Color(0xFF121A35)]), borderRadius: BorderRadius.circular(22), border: Border.all(color: purple.withOpacity(.4))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('READY TO\nDOMINATE?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.05)),
          const SizedBox(height: 10), const Text('Join tournaments. Climb the leaderboard.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 18), FilledButton.icon(onPressed: () {}, icon: const Icon(Icons.sports_esports), label: const Text('EXPLORE TOURNAMENTS')),
        ])),
      const SizedBox(height: 22),
      Row(children: [const Text('Your Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Spacer(), Text('DEMO DATA', style: TextStyle(fontSize: 10, color: blue))]),
      const SizedBox(height: 12),
      Row(children: [Expanded(child: _stat('Wallet Balance', '₹0.00', Icons.wallet, purple)), const SizedBox(width: 12), Expanded(child: _stat('Matches Played', '0', Icons.sports_esports, blue))]),
      const SizedBox(height: 24),
      const Text('Featured Tournaments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      const TournamentCard(game: 'BATTLE ROYALE', title: 'Venta Weekly Showdown', fee: 'Free Entry', prize: 'Prize pool announced soon', tag: 'OPEN'),
      const TournamentCard(game: 'SQUAD ARENA', title: 'Squad Clash Cup', fee: 'Coming Soon', prize: 'Registration not open', tag: 'SOON'),
      const SizedBox(height: 12),
      const Text('Note: This is a UI preview. No real registration or wallet transactions are active.', style: TextStyle(color: Colors.white54, fontSize: 11)),
    ]);
  }
}

Widget _stat(String title, String value, IconData icon, Color color) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color), const SizedBox(height: 12), Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11))]));

class TournamentCard extends StatelessWidget {
  final String game, title, fee, prize, tag;
  const TournamentCard({super.key, required this.game, required this.title, required this.fee, required this.prize, required this.tag});
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Text(game, style: const TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)), const Spacer(), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: purple.withOpacity(.2), borderRadius: BorderRadius.circular(20)), child: Text(tag, style: const TextStyle(color: purple, fontSize: 10, fontWeight: FontWeight.bold)))]), const SizedBox(height: 12), Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Row(children: [const Icon(Icons.confirmation_number_outlined, size: 16, color: Colors.white54), const SizedBox(width: 6), Text(fee, style: const TextStyle(color: Colors.white70)), const Spacer(), Text(prize, style: const TextStyle(color: Colors.white54, fontSize: 11))]) ]));
}

class TournamentPage extends StatelessWidget {
  const TournamentPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [const Text('Tournaments', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)), const SizedBox(height: 8), const Text('Find your next competition', style: TextStyle(color: Colors.white60)), const SizedBox(height: 20), const TournamentCard(game: 'BATTLE ROYALE', title: 'Venta Weekly Showdown', fee: 'Free Entry', prize: 'Prize pool announced soon', tag: 'OPEN'), const TournamentCard(game: 'SQUAD ARENA', title: 'Squad Clash Cup', fee: 'Coming Soon', prize: 'Registration not open', tag: 'SOON')]);
}

class WalletPage extends StatelessWidget {
  const WalletPage({super.key});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.account_balance_wallet, size: 60, color: purple), const SizedBox(height: 16), const Text('Wallet', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)), const SizedBox(height: 10), const Text('₹0.00', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)), const SizedBox(height: 16), const Text('Recharge and transaction history will be enabled after secure backend and payment gateway setup.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)), const SizedBox(height: 18), const Chip(label: Text('PAYMENTS NOT ENABLED'))])));
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [const Text('Player Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)), const SizedBox(height: 22), const CircleAvatar(radius: 38, backgroundColor: panel, child: Icon(Icons.person, size: 40, color: blue)), const SizedBox(height: 12), const Center(child: Text('Guest Player', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), const Center(child: Text('Firebase login will be connected next', style: TextStyle(color: Colors.white54, fontSize: 12))), const SizedBox(height: 24), const Card(child: ListTile(leading: Icon(Icons.login), title: Text('Sign In / Create Account'), subtitle: Text('Authentication UI coming in next milestone'))), const Card(child: ListTile(leading: Icon(Icons.badge_outlined), title: Text('Game UID'), subtitle: Text('Not set')))]);
}
