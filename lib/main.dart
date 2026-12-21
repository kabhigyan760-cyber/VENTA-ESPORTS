import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const VentaEsportsApp());
}

const bg = Color(0xFF080A12);
const panel = Color(0xFF141827);
const purple = Color(0xFF8B5CF6);
const blue = Color(0xFF38BDF8);

// Stop the UI from remaining in a permanent saving state when Firebase cannot respond.
Future<T> _withFirebaseTimeout<T>(Future<T> operation) =>
    operation.timeout(const Duration(seconds: 20));

// Refresh Firebase's ID token before owner writes so the email_verified
// claim used by Firestore Security Rules is current.
Future<User> _requireVerifiedOwner() async {
  final signedInUser = FirebaseAuth.instance.currentUser;
  if (signedInUser == null) throw StateError('Please sign in with the owner account.');
  await _withFirebaseTimeout(signedInUser.reload());
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.email?.toLowerCase() != 'abhigyankumar899@gmail.com') {
    throw StateError('Sign in with the configured owner email: abhigyankumar899@gmail.com.');
  }
  if (!user.emailVerified) {
    throw StateError('Owner email is not verified. Verify it, then sign out and sign in again.');
  }
  await _withFirebaseTimeout(user.getIdToken(true));
  return user;
}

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
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF101321), foregroundColor: Colors.white, centerTitle: false),
        cardTheme: CardThemeData(color: panel, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10))),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: panel,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white12)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.white12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: purple, width: 1.5)),
        ),
        snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return const AuthPage();
      if (user.email?.toLowerCase() == 'abhigyankumar899@gmail.com') {
        return const OwnerShell();
      }
      return const MainShell();
    },
  );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool signup = false, busy = false, obscure = true;
  String? error;

  Future<void> submit() async {
    final e = email.text.trim();
    final p = password.text;
    if (e.isEmpty || !e.contains('@') || p.length < 6) {
      setState(() => error = 'Valid email aur kam se kam 6-character password daalo.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      if (signup) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: e, password: p);
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: e, password: p);
      }
    } on FirebaseAuthException catch (ex) {
      setState(() => error = switch (ex.code) {
        'email-already-in-use' => 'Is email se account pehle se bana hai. Sign in karo.',
        'invalid-email' => 'Email address sahi nahi hai.',
        'weak-password' => 'Password aur strong rakho.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email ya password galat hai.',
        'network-request-failed' => 'Internet connection check karo.',
        'too-many-requests' => 'Bahut attempts hue. Thodi der baad try karo.',
        _ => ex.message ?? 'Authentication failed. Dobara try karo.',
      });
    } catch (_) {
      setState(() => error = 'Login nahi ho saka. Firebase setup aur internet check karo.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.bolt, size: 66, color: purple),
          const SizedBox(height: 10),
          const Text('VENTA ESPORTS', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 8),
          Text(signup ? 'Create your player account' : 'Sign in to continue', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 28),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: password, obscureText: obscure, decoration: InputDecoration(labelText: 'Password (6+ characters)', prefixIcon: const Icon(Icons.lock_outline), border: const OutlineInputBorder(), suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => obscure = !obscure)))),
          if (error != null) ...[const SizedBox(height: 12), Text(error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center)],
          const SizedBox(height: 20),
          FilledButton(onPressed: busy ? null : submit, child: Padding(padding: const EdgeInsets.all(14), child: Text(busy ? 'Please wait…' : signup ? 'CREATE ACCOUNT' : 'SIGN IN'))),
          TextButton(onPressed: busy ? null : () => setState(() { signup = !signup; error = null; }), child: Text(signup ? 'Already registered? Sign in' : 'New player? Create account')),
          const SizedBox(height: 10),
          const Text('Use a valid email. Password must be at least 6 characters.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      )),
    ))),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selected = 0;

  // Keep page instances alive when switching tabs. This avoids rebuilding
  // page trees and restarting their Firestore streams on every navigation.
  static const pages = <Widget>[
    HomePage(), TournamentPage(), WalletPage(), ProfilePage(), PlayerUpdatesPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final destinations = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      const NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Tournaments'),
      const NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
      const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
      const NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign), label: 'Updates'),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: selected, children: pages)),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101321),
        indicatorColor: purple.withOpacity(.22),
        selectedIndex: selected,
        onDestinationSelected: (i) => setState(() => selected = i),
        destinations: destinations,
      ),
    );
  }
}

class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});
  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int selected = 0;
  static const pages = <Widget>[
    OwnerOverviewPage(), OwnerDashboardPage(), OwnerPlayersPage(),
    OwnerWalletPage(), OwnerAnnouncementsPage(), OwnerAnalyticsPage(),
  ];
  static const labels = ['Overview', 'Tournaments', 'Players', 'Wallet', 'Updates', 'Analytics'];
  static const icons = [
    Icons.dashboard_rounded, Icons.emoji_events_rounded, Icons.groups_rounded,
    Icons.account_balance_wallet_rounded, Icons.campaign_rounded, Icons.insights_rounded,
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(
      elevation: 0,
      backgroundColor: const Color(0xFF101321),
      titleSpacing: 18,
      title: const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text('VENTA ESPORTS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
        Text('OWNER CONTROL CENTER', style: TextStyle(fontSize: 9, color: blue, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
      ]),
      actions: [IconButton(
        tooltip: 'Sign out',
        onPressed: () => FirebaseAuth.instance.signOut(),
        icon: const Icon(Icons.logout),
      )],
    ),
    body: SafeArea(child: Column(children: [
      Container(
        color: const Color(0xFF101321),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: List.generate(labels.length, (i) {
            final active = selected == i;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: active,
                showCheckmark: false,
                avatar: Icon(icons[i], size: 17, color: active ? Colors.white : blue),
                label: Text(labels[i]),
                selectedColor: purple,
                backgroundColor: panel,
                side: BorderSide(color: active ? purple : Colors.white12),
                labelStyle: TextStyle(color: active ? Colors.white : Colors.white70, fontWeight: active ? FontWeight.bold : FontWeight.w500),
                onSelected: (_) => setState(() => selected = i),
              ),
            );
          })),
        ),
      ),
      Expanded(child: IndexedStack(index: selected, children: pages)),
    ])),
  );
}

class OwnerOverviewPage extends StatelessWidget {
  const OwnerOverviewPage({super.key});

  Widget metric(String title, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(.25))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color), const SizedBox(height: 12),
      Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
      Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11)),
    ]),
  );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF30205D), Color(0xFF101A35)]),
        borderRadius: BorderRadius.circular(20), border: Border.all(color: purple.withOpacity(.5)),
      ),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('COMMAND CENTER', style: TextStyle(color: blue, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.bold)),
        SizedBox(height: 8), Text('Owner Overview', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        SizedBox(height: 5), Text('Manage tournaments, players and updates from one place.', style: TextStyle(color: Colors.white70)),
      ]),
    ),
    const SizedBox(height: 18),
    const Text('LIVE PLATFORM SNAPSHOT', style: TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
    const SizedBox(height: 10),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('registrations').snapshots(),
      builder: (context, s) {
        final count = s.data?.docs.length;
        return GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.65,
          children: [
            metric('Registrations', count?.toString() ?? (s.hasError ? '—' : '…'), Icons.groups_rounded, blue),
            metric('Active tournaments', '—', Icons.emoji_events_rounded, purple),
            metric('Wallet operations', 'Disabled', Icons.account_balance_wallet_rounded, Colors.orangeAccent),
            metric('Pending review', '—', Icons.pending_actions_rounded, Colors.amber),
          ],
        );
      },
    ),
    const SizedBox(height: 16),
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, color: blue), SizedBox(width: 10),
        Expanded(child: Text('Some totals stay unavailable until secure owner-only Firestore rules and backend summaries are configured. Wallet is read-only; no real payments or payouts are active.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4))),
      ]),
    ),
  ]);
}

class OwnerPlayersPage extends StatelessWidget {
  const OwnerPlayersPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Player Management', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5), const Text('Registration directory and player IDs', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 14),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('registrations').orderBy('createdAt', descending: true).limit(100).snapshots(),
      builder: (context, s) {
        if (s.hasError) return const Text('Player list unavailable. Owner-only Firestore read rules must be published first.', style: TextStyle(color: Colors.orangeAccent));
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        if (s.data!.docs.isEmpty) return const Text('No player registrations yet.', style: TextStyle(color: Colors.white60));
        return Column(children: s.data!.docs.map((doc) {
          final d = doc.data();
          return Card(color: panel, child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0x332C9BFF), child: Icon(Icons.person, color: blue)),
            title: Text((d['email'] as String?) ?? 'Player'),
            subtitle: Text('${d['tournamentTitle'] ?? 'Tournament'} • ${d['status'] ?? 'registered'}'),
            trailing: IconButton(icon: const Icon(Icons.copy, color: blue), onPressed: () {
              Clipboard.setData(ClipboardData(text: (d['uid'] as String?) ?? ''));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Player UID copied.')));
            }),
          ));
        }).toList());
      },
    ),
  ]);
}

class OwnerWalletPage extends StatelessWidget {
  const OwnerWalletPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Wallet Overview', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5), const Text('Read-only financial status', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 18),
    Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF30205D), Color(0xFF121A35)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: purple.withOpacity(.4))),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('PAYMENTS', style: TextStyle(color: blue, letterSpacing: 1.5, fontSize: 11)),
        SizedBox(height: 10), Text('Not connected', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        SizedBox(height: 6), Text('No live deposits, withdrawals or payouts are enabled.', style: TextStyle(color: Colors.white70)),
      ]),
    ),
    const SizedBox(height: 14),
    const ListTile(leading: Icon(Icons.lock_outline, color: blue), title: Text('Wallet ledger'), subtitle: Text('Will show verified credits/debits after a trusted server backend is configured.')),
    const ListTile(leading: Icon(Icons.receipt_long, color: blue), title: Text('Transaction reports'), subtitle: Text('No live payment transactions are currently recorded.')),
    const Text('Do not treat player wallet balances as owner revenue. Any future payment setup requires adult-managed merchant onboarding and legal review.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
  ]);
}

class OwnerAnnouncementsPage extends StatefulWidget {
  const OwnerAnnouncementsPage({super.key});
  @override
  State<OwnerAnnouncementsPage> createState() => _OwnerAnnouncementsPageState();
}

class _OwnerAnnouncementsPageState extends State<OwnerAnnouncementsPage> {
  final titleController = TextEditingController();
  final messageController = TextEditingController();
  bool publishing = false;

  @override
  void dispose() {
    titleController.dispose();
    messageController.dispose();
    super.dispose();
  }

  Future<void> publish() async {
    final title = titleController.text.trim();
    final message = messageController.text.trim();
    if (title.length < 3 || title.length > 80 || message.isEmpty || message.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title 3–80 characters aur message 1–1000 characters ka hona chahiye.')),
      );
      return;
    }
    setState(() => publishing = true);
    try {
      final user = await _requireVerifiedOwner();
      await _withFirebaseTimeout(FirebaseFirestore.instance.collection('announcements').add({
        'title': title,
        'message': message,
        'published': true,
        'authorUid': user.uid,
        'authorEmail': user.email,
        'createdAt': FieldValue.serverTimestamp(),
      }));
      if (!mounted) return;
      titleController.clear();
      messageController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Announcement players ke Updates feed mein publish ho gaya.')),
      );
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Publish failed [${e.code}]: ${e.message ?? 'Firestore rejected the request'}')),
        );
      }
    } on TimeoutException {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase response nahi aaya (20 sec). Internet, Firebase project aur Firestore rules check karo.')),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Announcement publish nahi hua: $e')),
      );
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Announcements', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5),
    const Text('Publish updates to the player app feed', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 16),
    TextField(controller: titleController, maxLength: 80, textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Announcement title', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: messageController, maxLength: 1000, minLines: 4, maxLines: 6,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true, border: OutlineInputBorder())),
    const SizedBox(height: 12),
    SizedBox(width: double.infinity, child: FilledButton(
      onPressed: publishing ? null : publish,
      child: Text(publishing ? 'PUBLISHING…' : 'PUBLISH ANNOUNCEMENT'),
    )),
    const SizedBox(height: 10),
    const Text('Published updates appear in the player Home feed. This is an in-app feed; push notifications are not enabled.',
      style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
    const SizedBox(height: 22),
    const Text('Published announcements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('announcements').orderBy('createdAt', descending: true).limit(50).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Announcements load nahi hue. Firestore rules deploy check karo.', style: TextStyle(color: Colors.orangeAccent));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Text('Abhi koi announcement publish nahi hua.', style: TextStyle(color: Colors.white60));
        return Column(children: snapshot.data!.docs.map((doc) {
          final data = doc.data();
          return Card(color: panel, child: ListTile(
            leading: const Icon(Icons.campaign_outlined, color: blue),
            title: Text((data['title'] as String?) ?? 'Announcement'),
            subtitle: Text((data['message'] as String?) ?? ''),
          ));
        }).toList());
      },
    ),
  ]);
}

class PlayerAnnouncementsFeed extends StatelessWidget {
  const PlayerAnnouncementsFeed({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Latest Updates', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('announcements')
          .where('published', isEqualTo: true).limit(50).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Updates abhi load nahi ho paaye.', style: TextStyle(color: Colors.white54));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const Text('Abhi koi naya update nahi hai.', style: TextStyle(color: Colors.white54));
          final docs = [...snapshot.data!.docs];
          docs.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];
            if (aTime is Timestamp && bTime is Timestamp) return bTime.compareTo(aTime);
            return 0;
          });
          return Column(children: docs.take(5).map((doc) {
            final data = doc.data();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: purple.withOpacity(.22))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.campaign, color: purple, size: 18), const SizedBox(width: 8),
                  Expanded(child: Text((data['title'] as String?) ?? 'Announcement', style: const TextStyle(fontWeight: FontWeight.bold))) ]),
                const SizedBox(height: 7),
                Text((data['message'] as String?) ?? '', style: const TextStyle(color: Colors.white70, height: 1.35)),
              ]),
            );
          }).toList());
        },
      ),
    ],
  );
}

class OwnerAnalyticsPage extends StatelessWidget {
  const OwnerAnalyticsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Analytics', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
    const SizedBox(height: 5), const Text('Platform activity snapshot', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 18),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('registrations').snapshots(),
      builder: (context, s) {
        final count = s.data?.docs.length;
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TOTAL REGISTRATIONS', style: TextStyle(color: blue, fontSize: 11, letterSpacing: 1)),
            const SizedBox(height: 8),
            Text(count?.toString() ?? (s.hasError ? 'Unavailable' : 'Loading…'), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
            if (s.hasError) const Text('Owner-only Firestore read access is not configured.', style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
          ]),
        );
      },
    ),
    const SizedBox(height: 14),
    const Text('More charts require reliable event timestamps and backend aggregation. No estimates are shown as real analytics.', style: TextStyle(color: Colors.white60, fontSize: 12)),
  ]);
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
          const Text('READY TO\\nDOMINATE?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.05)),
          const SizedBox(height: 10), const Text('Join tournaments. Climb the leaderboard.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 18), FilledButton.icon(onPressed: () {}, icon: const Icon(Icons.sports_esports), label: const Text('EXPLORE TOURNAMENTS')),
        ])),
      const SizedBox(height: 22),
      Row(children: [const Text('Your Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Spacer(), Text('DEMO DATA', style: TextStyle(fontSize: 10, color: blue))]),
      const SizedBox(height: 12),
      Row(children: [Expanded(child: _stat('Wallet Balance', '₹0.00', Icons.wallet, purple)), const SizedBox(width: 12), Expanded(child: _stat('Matches Played', '0', Icons.sports_esports, blue))]),
      const SizedBox(height: 24),
      const PlayerAnnouncementsFeed(),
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

  Future<void> _register(BuildContext context, String tournamentId, String title) async {
    // This is a self-confirmation gate. WhatsApp Channels do not expose a
    // supported API here to verify a user's follow status automatically.
    final followed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var confirmed = false;
        return StatefulBuilder(builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: panel,
          title: const Text('Follow VENTA ESPORTS first'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tournament registration se pehle hamara WhatsApp Channel follow karo.'),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('OPEN WHATSAPP CHANNEL'),
              onPressed: () async {
                final uri = Uri.parse('https://whatsapp.com/channel/0029Vb9CNdj0rGiTv3gYrT0L');
                if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && dialogContext.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp channel open nahi hua. Link manually open karo.')));
                }
              },
            )),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: confirmed,
              onChanged: (value) => setDialogState(() => confirmed = value ?? false),
              title: const Text('Maine channel follow kar liya hai'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const Text('Note: App WhatsApp follow status ko automatically verify nahi kar sakti; confirmation player khud karta hai.', style: TextStyle(color: Colors.white60, fontSize: 11)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('CANCEL')),
            FilledButton(
              onPressed: confirmed ? () => Navigator.pop(dialogContext, true) : null,
              child: const Text('CONTINUE REGISTRATION'),
            ),
          ],
        ));
      },
    );
    if (followed != true || !context.mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = FirebaseFirestore.instance.collection('registrations').doc('${user.uid}_$tournamentId');
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) throw Exception('You are already registered for this tournament.');
        tx.set(ref, {
          'uid': user.uid,
          'email': user.email ?? '',
          'tournamentId': tournamentId,
          'tournamentTitle': title,
          'feePaise': 0,
          'status': 'registered',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Registration successful!')));
    } on FirebaseException catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Registration failed: ${e.message ?? e.code}')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Tournaments', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
    const SizedBox(height: 8),
    const Text('Find your next competition', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 20),
    const Text('Available Tournaments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('tournaments').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Tournament list load nahi hui. Firestore read rules check karo.', style: TextStyle(color: Colors.orangeAccent));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = [...snapshot.data!.docs];
        docs.sort((a, b) {
          final at = a.data()['updatedAt'];
          final bt = b.data()['updatedAt'];
          final ad = at is Timestamp ? at : Timestamp(0, 0);
          final bd = bt is Timestamp ? bt : Timestamp(0, 0);
          return bd.compareTo(ad);
        });
        if (docs.isEmpty) return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
          child: const Text('Abhi owner ne koi tournament publish nahi kiya hai.', style: TextStyle(color: Colors.white60)),
        );
        return Column(children: docs.map((doc) {
          final d = doc.data();
          final title = d['title'] as String? ?? doc.id;
          final game = d['game'] as String? ?? 'ESPORTS';
          final status = d['status'] as String? ?? 'OPEN';
          final startValue = d['scheduledStart'];
          final startAt = startValue is Timestamp ? startValue.toDate().toLocal() : null;
          final started = startAt == null || !DateTime.now().isBefore(startAt);
          final isOpen = (d['registrationOpen'] as bool? ?? status.toLowerCase() == 'open');
          final displayStatus = started ? 'LIVE' : startAt != null ? 'SCHEDULED' : status.toUpperCase();
          final timeLabel = startAt == null ? 'Start time not set' : started ? 'Tournament is LIVE now' : 'Starts ${startAt.toString().substring(0, 16)}';
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(game.toUpperCase(), style: const TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const Spacer(),
                Text(displayStatus, style: TextStyle(color: started ? Colors.greenAccent : Colors.orangeAccent, fontSize: 10, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text('Tournament ID: ${doc.id}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
              const SizedBox(height: 8),
              Text(timeLabel, style: TextStyle(color: started ? Colors.greenAccent : blue, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: isOpen ? () => _register(context, doc.id, title) : null,
                icon: const Icon(Icons.sports_esports),
                label: Text(isOpen ? 'REGISTER FREE' : 'REGISTRATION CLOSED'),
              )),
            ]),
          );
        }).toList());
      },
    ),
    const SizedBox(height: 22),
    const Text('My Registrations', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('registrations')
          .where('uid', isEqualTo: FirebaseAuth.instance.currentUser!.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Registrations load nahi ho paaye. Firestore rules check karo.', style: TextStyle(color: Colors.white54));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Text('Abhi kisi tournament mein registration nahi hai.', style: TextStyle(color: Colors.white54));
        return Column(children: snapshot.data!.docs.map((doc) {
          final data = doc.data();
          return Card(color: panel, child: ListTile(
            leading: const Icon(Icons.confirmation_number_outlined, color: blue),
            title: Text((data['tournamentTitle'] as String?) ?? 'Tournament'),
            subtitle: Text((data['status'] as String?) ?? 'Registration submitted'),
            trailing: const Icon(Icons.check_circle_outline, color: Colors.greenAccent),
          ));
        }).toList());
      },
    ),
    const SizedBox(height: 12),
    const Text('Only free registration is enabled right now. Paid entry stays disabled until secure payment verification is added.', style: TextStyle(color: Colors.white54, fontSize: 11)),
  ]);
}

class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  String _inr(int paise) {
    final rupees = paise.abs() ~/ 100;
    final cents = (paise.abs() % 100).toString().padLeft(2, '0');
    return '₹$rupees.$cents';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final wallet = FirebaseFirestore.instance.collection('users').doc(uid).collection('wallet').doc('summary');
    final transactions = FirebaseFirestore.instance.collection('users').doc(uid).collection('transactions').orderBy('createdAt', descending: true).limit(20);
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('My Wallet', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('Your balance is maintained in Indian Rupees (INR).', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 18),
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: wallet.snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          final paise = (data?['balancePaise'] as num?)?.toInt() ?? 0;
          return Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF39216F), Color(0xFF121A35)]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: purple.withOpacity(.35)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.account_balance_wallet_outlined, color: Colors.white70, size: 19),
                const SizedBox(width: 8),
                const Text('AVAILABLE BALANCE', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2)),
                const Spacer(),
                const Text('INR', style: TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 12),
              Text(_inr(paise), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: .3)),
              const SizedBox(height: 8),
              const Text('1 rupee = 100 paise • Secure server-managed balance', style: TextStyle(color: Colors.white60, fontSize: 11)),
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData)
                const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
              if (snapshot.hasError)
                const Padding(padding: EdgeInsets.only(top: 8), child: Text('Wallet load nahi hua. Firestore rules check karo.', style: TextStyle(color: Colors.redAccent))),
            ]),
          );
        },
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('ADD MONEY'),
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
        )),
        const SizedBox(width: 12),
        Expanded(child: OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.account_balance_outlined),
          label: const Text('WITHDRAW'),
          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
        )),
      ]),
      const SizedBox(height: 10),
      const Text('Deposits and withdrawals are not active yet. They will remain disabled until the required adult-managed account, legal checks and secure payment backend are in place.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.4)),
      const SizedBox(height: 24),
      const Row(children: [
        Text('Transaction History', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Spacer(),
        Text('LATEST 20', style: TextStyle(color: blue, fontSize: 10, letterSpacing: 1)),
      ]),
      const SizedBox(height: 10),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: transactions.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Transaction history unavailable. Check Firestore rules.', style: TextStyle(color: Colors.white54));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
            child: const Column(children: [
              Icon(Icons.receipt_long_outlined, size: 30, color: Colors.white38),
              SizedBox(height: 8),
              Text('No transactions yet', style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              Text('Your wallet activity will appear here.', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ]),
          );
          return Column(children: snapshot.data!.docs.map((doc) {
            final d = doc.data();
            final amountPaise = (d['amountPaise'] as num?)?.toInt() ?? 0;
            final credit = d['type'] == 'credit';
            return Card(color: panel, child: ListTile(
              leading: CircleAvatar(
                backgroundColor: (credit ? Colors.greenAccent : Colors.orangeAccent).withOpacity(.12),
                child: Icon(credit ? Icons.south_west : Icons.north_east, color: credit ? Colors.greenAccent : Colors.orangeAccent),
              ),
              title: Text((d['description'] as String?) ?? 'Wallet transaction'),
              subtitle: Text((d['status'] as String?) ?? 'Recorded'),
              trailing: Text('${credit ? '+' : '-'}${_inr(amountPaise)}', style: TextStyle(fontWeight: FontWeight.bold, color: credit ? Colors.greenAccent : Colors.orangeAccent)),
            ));
          }).toList());
        },
      ),
    ]);
  }
}



class PlayerUpdatesPage extends StatelessWidget {
  const PlayerUpdatesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final registrations = FirebaseFirestore.instance.collection('registrations').where('uid', isEqualTo: uid).snapshots();
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Player Updates', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 5),
      const Text('Owner announcements, tournament activity, match access and your results.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 18),
      const Text('ANNOUNCEMENTS', style: TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
      const SizedBox(height: 8),
      const PlayerAnnouncementsFeed(),
      const SizedBox(height: 18),
      const Text('MY REGISTERED TOURNAMENTS', style: TextStyle(color: blue, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
      const SizedBox(height: 8),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: registrations,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Registration data load nahi hua. Firestore rules check karo.', style: TextStyle(color: Colors.orangeAccent));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const Text('Kisi tournament mein registration nahi hai. Register karne ke baad updates yahan dikhenge.', style: TextStyle(color: Colors.white60));
          return Column(children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            final tournamentId = data['tournamentId'] as String? ?? '';
            final title = data['tournamentTitle'] as String? ?? 'Tournament';
            if (tournamentId.isEmpty) return const SizedBox.shrink();
            return _RegisteredTournamentUpdateCard(tournamentId: tournamentId, fallbackTitle: title);
          }).toList());
        },
      ),
      const SizedBox(height: 14),
      const Text('Wallet balance aur transaction history aapke private My Wallet tab mein hi rehte hain.', style: TextStyle(color: Colors.white54, fontSize: 11)),
    ]);
  }
}

class _RegisteredTournamentUpdateCard extends StatelessWidget {
  final String tournamentId;
  final String fallbackTitle;
  const _RegisteredTournamentUpdateCard({required this.tournamentId, required this.fallbackTitle});
  @override
  Widget build(BuildContext context) {
    final tournament = FirebaseFirestore.instance.collection('tournaments').doc(tournamentId);
    final match = tournament.collection('matchDetails').doc('credentials');
    final result = tournament.collection('results').doc(FirebaseAuth.instance.currentUser!.uid);
    return Card(color: panel, margin: const EdgeInsets.only(bottom: 12), child: Padding(
      padding: const EdgeInsets.all(14),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: tournament.snapshots(),
        builder: (context, tournamentSnapshot) {
          final td = tournamentSnapshot.data?.data();
          final title = (td?['title'] as String?) ?? fallbackTitle;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const Icon(Icons.emoji_events_outlined, color: purple), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)))]),
            const SizedBox(height: 8),
            Text(tournamentSnapshot.hasError ? 'Tournament update unavailable.' : td == null ? 'Tournament details are being prepared.' : 'Tournament details updated by owner.', style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const Divider(color: Colors.white12, height: 22),
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: match.snapshots(),
              builder: (context, matchSnapshot) {
                final md = matchSnapshot.data?.data();
                if (matchSnapshot.hasError) return const Text('Match details abhi load nahi ho paaye.', style: TextStyle(color: Colors.orangeAccent, fontSize: 12));
                if (md == null) return const Row(children: [Icon(Icons.lock_outline, size: 17, color: Colors.white54), SizedBox(width: 7), Text('Match ID / password abhi publish nahi hua.', style: TextStyle(color: Colors.white60, fontSize: 12))]);
                return Container(width: double.infinity, padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('REGISTERED PLAYER MATCH ACCESS', style: TextStyle(color: blue, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SelectableText('Match ID: ${md['matchId'] ?? 'Not set'}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 5),
                  SelectableText('Password: ${md['password'] ?? 'Not set'}'),
                ]));
              },
            ),
            const SizedBox(height: 10),
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: result.snapshots(),
              builder: (context, resultSnapshot) {
                final rd = resultSnapshot.data?.data();
                if (resultSnapshot.hasError) return const Text('Your result is not available yet.', style: TextStyle(color: Colors.white54, fontSize: 12));
                if (rd == null) return const Text('Winner / prize result pending.', style: TextStyle(color: Colors.white54, fontSize: 12));
                return Container(width: double.infinity, padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.green.withOpacity(.08), borderRadius: BorderRadius.circular(10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR RESULT & PRIZE', style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(rd['prizeTitle'] as String? ?? 'Prize recorded'),
                  if ((rd['prizeAmount'] as String? ?? '').isNotEmpty) Text('Prize: ${rd['prizeAmount']}'),
                  Text('Status: ${rd['payoutStatus'] ?? 'pending'}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]));
              },
            ),
          ]);
        },
      ),
    ));
  }
}

class OwnerDashboardPage extends StatefulWidget {
  const OwnerDashboardPage({super.key});
  @override
  State<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends State<OwnerDashboardPage> {
  final tournamentId = TextEditingController();
  final tournamentTitle = TextEditingController();
  final matchId = TextEditingController();
  final matchPassword = TextEditingController();
  final winnerUid = TextEditingController();
  final prizeTitle = TextEditingController();
  final prizeAmount = TextEditingController();
  String prizeStatus = 'pending';
  DateTime? scheduledStart;
  bool registrationOpen = true;
  bool busy = false;
  String? message;

  bool get isOwner => FirebaseAuth.instance.currentUser?.email?.toLowerCase() == 'abhigyankumar899@gmail.com';
  CollectionReference<Map<String, dynamic>> get tournaments => FirebaseFirestore.instance.collection('tournaments');

  Future<void> _publishTournament() async {
    final id = tournamentId.text.trim();
    final title = tournamentTitle.text.trim();
    if (id.isEmpty || title.length < 3) {
      setState(() => message = 'Tournament ID aur kam se kam 3-character title bharna zaroori hai.');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      await _requireVerifiedOwner();
      await _withFirebaseTimeout(tournaments.doc(id).set({
        'title': title,
        'game': 'BATTLE ROYALE',
        'status': scheduledStart != null && scheduledStart!.isAfter(DateTime.now()) ? 'scheduled' : 'open',
        'registrationOpen': registrationOpen,
        'scheduledStart': scheduledStart == null ? null : Timestamp.fromDate(scheduledStart!.toUtc()),
        'updatedAt': FieldValue.serverTimestamp(),
        'publishedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)));
      if (mounted) setState(() => message = 'Tournament player list ke liye publish ho gaya.');
    } on FirebaseException catch (e) {
      if (mounted) setState(() => message = 'Publish failed [${e.code}]: ${e.message ?? 'Firestore rejected the request'}. Check deployed rules and owner verification.');
    } on TimeoutException {
      if (mounted) setState(() => message = 'Firebase 20 seconds mein reply nahi kar raha. Internet, project config aur Firestore rules check karo.');
    } catch (e) {
      if (mounted) setState(() => message = 'Publish failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _saveMatch() async {
    final id = tournamentId.text.trim();
    if (id.isEmpty || matchId.text.trim().isEmpty || matchPassword.text.trim().isEmpty) {
      setState(() => message = 'Tournament ID, Match ID aur password teeno bharna zaroori hai.');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      await _requireVerifiedOwner();
      await _withFirebaseTimeout(tournaments.doc(id).set({
        'title': tournamentTitle.text.trim().isEmpty ? id : tournamentTitle.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)));
      await _withFirebaseTimeout(tournaments.doc(id).collection('matchDetails').doc('credentials').set({
        'matchId': matchId.text.trim(),
        'password': matchPassword.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }));
      if (mounted) setState(() => message = 'Match details securely saved for this tournament.');
    } on FirebaseException catch (e) {
      if (mounted) setState(() => message = 'Save failed [${e.code}]: ${e.message ?? 'Firestore rejected the request'}. Check deployed rules and owner verification.');
    } on TimeoutException {
      if (mounted) setState(() => message = 'Firebase 20 seconds mein reply nahi kar raha. Internet, project config aur Firestore rules check karo.');
    } catch (e) {
      if (mounted) setState(() => message = 'Save failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _saveWinner() async {
    final tid = tournamentId.text.trim();
    final uid = winnerUid.text.trim();
    if (tid.isEmpty || uid.isEmpty || prizeTitle.text.trim().isEmpty) {
      setState(() => message = 'Tournament ID, winner UID aur prize title bharna zaroori hai.');
      return;
    }
    setState(() { busy = true; message = null; });
    try {
      await _requireVerifiedOwner();
      await _withFirebaseTimeout(tournaments.doc(tid).collection('results').doc(uid).set({
        'uid': uid,
        'prizeTitle': prizeTitle.text.trim(),
        'prizeAmount': prizeAmount.text.trim(),
        'payoutStatus': prizeStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)));
      if (mounted) setState(() => message = 'Winner aur prize status saved.');
    } on FirebaseException catch (e) {
      if (mounted) setState(() => message = 'Save failed [${e.code}]: ${e.message ?? 'Firestore rejected the request'}. Check deployed rules and owner verification.');
    } on TimeoutException {
      if (mounted) setState(() => message = 'Firebase 20 seconds mein reply nahi kar raha. Internet, project config aur Firestore rules check karo.');
    } catch (e) {
      if (mounted) setState(() => message = 'Save failed: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    tournamentId.dispose(); tournamentTitle.dispose(); matchId.dispose();
    matchPassword.dispose(); winnerUid.dispose(); prizeTitle.dispose(); prizeAmount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isOwner) return const Center(child: Text('Access denied.'));
    final user = FirebaseAuth.instance.currentUser!;
    if (!user.emailVerified) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Owner Dashboard', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),
        const Text('Owner email verification required. Verify the owner email before using admin controls.', style: TextStyle(color: Colors.orangeAccent)),
        const SizedBox(height: 12),
        FilledButton(onPressed: () async {
          try {
            await user.sendEmailVerification();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification email sent.')));
          } catch (e) {
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not send verification email: $e')));
          }
        }, child: const Text('SEND VERIFICATION EMAIL')),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Owner Dashboard', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('Admin controls • Match access • Winner records', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.greenAccent.withOpacity(.35))), child: const Row(children: [Icon(Icons.verified_user, color: Colors.greenAccent), SizedBox(width: 10), Expanded(child: Text('Verified owner account', style: TextStyle(fontWeight: FontWeight.bold)))])),
      const SizedBox(height: 22),
      const Text('Tournament Schedule & Registration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(scheduledStart == null ? 'Start time: Not scheduled' : 'Starts: ${scheduledStart!.toLocal().toString().substring(0, 16)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(onPressed: busy ? null : () async { final now = DateTime.now(); final picked = await showDatePicker(context: context, initialDate: scheduledStart ?? now, firstDate: now.subtract(const Duration(days: 1)), lastDate: now.add(const Duration(days: 365))); if (picked != null && mounted) setState(() { final old = scheduledStart ?? now.add(const Duration(hours: 1)); scheduledStart = DateTime(picked.year, picked.month, picked.day, old.hour, old.minute); }); }, icon: const Icon(Icons.calendar_month), label: const Text('Choose date')),
          OutlinedButton.icon(onPressed: busy ? null : () async { final picked = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(scheduledStart ?? DateTime.now().add(const Duration(hours: 1)))); if (picked != null && mounted) setState(() { final base = scheduledStart ?? DateTime.now(); scheduledStart = DateTime(base.year, base.month, base.day, picked.hour, picked.minute); }); }, icon: const Icon(Icons.schedule), label: const Text('Choose time')),
        ]),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Allow advance registration'), subtitle: const Text('Players can register before scheduled start'), value: registrationOpen, onChanged: busy ? null : (v) => setState(() => registrationOpen = v)),
        const Text('Save & publish ke baad player app mein schedule/countdown dikhega. Start time par card LIVE show karega.', style: TextStyle(color: Colors.white60, fontSize: 11)),
      ])),
      const SizedBox(height: 18),
      const Text('Tournament & Match ID / Password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      TextField(controller: tournamentId, decoration: const InputDecoration(labelText: 'Tournament ID (example: weekly_showdown)', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: tournamentTitle, decoration: const InputDecoration(labelText: 'Tournament title', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      SizedBox(width: double.infinity, child: OutlinedButton.icon(
        onPressed: busy ? null : _publishTournament,
        icon: const Icon(Icons.publish),
        label: Text(busy ? 'SAVING…' : 'PUBLISH TOURNAMENT TO PLAYERS'),
      )),
      const SizedBox(height: 10),
      TextField(controller: matchId, decoration: const InputDecoration(labelText: 'Match ID', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: matchPassword, obscureText: true, decoration: const InputDecoration(labelText: 'Match password', border: OutlineInputBorder())),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: busy ? null : _saveMatch, icon: const Icon(Icons.lock_outline), label: Text(busy ? 'SAVING…' : 'SAVE MATCH DETAILS')),
      const SizedBox(height: 24),
      const Divider(color: Colors.white24),
      const SizedBox(height: 12),
      const Text('Winner & Prize Management', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      TextField(controller: winnerUid, decoration: const InputDecoration(labelText: 'Winner player UID', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: prizeTitle, decoration: const InputDecoration(labelText: 'Prize title / description', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: prizeAmount, keyboardType: TextInputType.text, decoration: const InputDecoration(labelText: 'Prize amount / item (record only)', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: prizeStatus,
        decoration: const InputDecoration(labelText: 'Prize status', border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 'pending', child: Text('Pending')),
          DropdownMenuItem(value: 'approved', child: Text('Approved')),
          DropdownMenuItem(value: 'paid', child: Text('Paid / delivered')),
        ],
        onChanged: busy ? null : (v) { if (v != null) setState(() => prizeStatus = v); },
      ),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: busy ? null : _saveWinner, icon: const Icon(Icons.emoji_events_outlined), label: Text(busy ? 'SAVING…' : 'SAVE WINNER & PRIZE')),
      if (message != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(message!, style: TextStyle(color: message!.contains('failed') ? Colors.orangeAccent : Colors.greenAccent))),
      const SizedBox(height: 20),
      const Text('Recent registrations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('registrations').orderBy('createdAt', descending: true).limit(30).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Text('Could not load registrations. Publish the updated Firestore rules.', style: TextStyle(color: Colors.white54));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return const Text('No registrations yet.', style: TextStyle(color: Colors.white54));
          return Column(children: snapshot.data!.docs.map((doc) {
            final d = doc.data();
            return Card(color: panel, child: ListTile(
              leading: const Icon(Icons.person_outline, color: blue),
              title: Text((d['email'] as String?) ?? (d['uid'] as String? ?? 'Player')),
              subtitle: Text('${d['tournamentTitle'] ?? 'Tournament'} • ${d['status'] ?? 'registered'}'),
              trailing: IconButton(icon: const Icon(Icons.copy, color: blue), onPressed: () {
                Clipboard.setData(ClipboardData(text: (d['uid'] as String?) ?? ''));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Player UID copied.')));
              }),
            ));
          }).toList());
        },
      ),
      const SizedBox(height: 12),
      const Text('Prize status is a record only. This dashboard does not transfer money or trigger payouts.', style: TextStyle(color: Colors.white54, fontSize: 11)),
    ]);
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final gameUid = TextEditingController();
  bool loading = true, saving = false;
  String? savedUid, message;

  DocumentReference<Map<String, dynamic>> get profileRef => FirebaseFirestore.instance
      .collection('users').doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('profile').doc('public');

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final doc = await profileRef.get();
      savedUid = doc.data()?['gameUid'] as String?;
      gameUid.text = savedUid ?? '';
    } catch (_) {
      message = 'Profile load nahi hua. Firestore rules publish check karo.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveGameUid() async {
    final value = gameUid.text.trim();
    if (value.length < 3 || value.length > 40) {
      setState(() => message = 'Game UID 3 se 40 characters ka hona chahiye.');
      return;
    }
    setState(() { saving = true; message = null; });
    try {
      await profileRef.set({
        'gameUid': value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) setState(() { savedUid = value; message = 'Game UID saved.'; });
    } on FirebaseException catch (e) {
      if (mounted) setState(() => message = 'Save failed: ${e.message ?? e.code}');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    gameUid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Player Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
    const SizedBox(height: 22),
    const CircleAvatar(radius: 38, backgroundColor: panel, child: Icon(Icons.person, size: 40, color: blue)),
    const SizedBox(height: 12),
    Center(child: Text(FirebaseAuth.instance.currentUser?.email ?? 'Player', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    const Center(child: Text('Signed in with Firebase', style: TextStyle(color: Colors.white54, fontSize: 12))),
    const SizedBox(height: 24),
    const Card(child: ListTile(leading: Icon(Icons.verified_user_outlined), title: Text('Account Status'), subtitle: Text('Email / Password authentication'))),
    const SizedBox(height: 14),
    const Text('Game Profile', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    TextField(controller: gameUid, enabled: !loading && !saving, maxLength: 40, decoration: const InputDecoration(labelText: 'Game UID / Player ID', hintText: 'Enter your in-game ID', border: OutlineInputBorder(), prefixIcon: Icon(Icons.badge_outlined))),
    const SizedBox(height: 8),
    FilledButton.icon(onPressed: loading || saving ? null : saveGameUid, icon: const Icon(Icons.save_outlined), label: Text(saving ? 'SAVING…' : 'SAVE GAME UID')),
    if (message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message!, style: TextStyle(color: message == 'Game UID saved.' ? Colors.greenAccent : Colors.orangeAccent))),
    if (savedUid != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Saved UID: $savedUid', style: const TextStyle(color: Colors.white60))),
    const SizedBox(height: 22),
    FilledButton.icon(onPressed: () async { await FirebaseAuth.instance.signOut(); }, icon: const Icon(Icons.logout), label: const Text('SIGN OUT')),
  ]);
}
