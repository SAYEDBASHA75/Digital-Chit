import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'constants/config.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/my_chits_screen.dart';
import 'screens/payments_screen.dart';
import 'screens/members_screen.dart';
import 'screens/kyc_screen.dart';
import 'screens/create_group_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/ai_dashboard_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(const DigitalChitFundApp());
}

class DigitalChitFundApp extends StatelessWidget {
  const DigitalChitFundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digital Chit Fund',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          return const MainShell();
        }
        return const AuthScreen();
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String userRole = 'member';

  @override
  void initState() {
    super.initState();
    loadRole();
  }

  Future<void> loadRole() async {
    final role = await ApiService.fetchUserRole();
    if (mounted) setState(() => userRole = role);
  }

  void selectTab(int index) {
    setState(() => _selectedIndex = index);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.currentUser;
    final userName = user?.userMetadata?['name']?.toString() ??
        user?.email?.split('@').first ??
        'User';
    final email = user?.email ?? '';
    final isAdmin = userRole == 'admin';

    // Build nav list dynamically based on role
    final List<Map<String, dynamic>> allNavItems = [
      {
        'title': 'Dashboard',
        'icon': Icons.dashboard_outlined,
        'screen': DashboardScreen(onNavigateTab: (i) => setState(() => _selectedIndex = i)),
        'adminOnly': false,
      },
      {
        'title': 'My Chits',
        'icon': Icons.format_list_bulleted,
        'screen': const MyChitsScreen(),
        'adminOnly': false,
      },
      {
        'title': 'Payments',
        'icon': Icons.credit_card,
        'screen': const PaymentsScreen(),
        'adminOnly': false,
      },
      {
        'title': 'Members',
        'icon': Icons.people_outline,
        'screen': const MembersScreen(),
        'adminOnly': false,
      },
      {
        'title': isAdmin ? 'KYC & Member Review' : 'KYC Verification',
        'icon': Icons.verified_user_outlined,
        'screen': const KycScreen(),
        'adminOnly': false,
      },
      {
        'title': 'Create Group',
        'icon': Icons.add_circle_outline,
        'screen': CreateGroupScreen(onGroupCreated: () => setState(() => _selectedIndex = 0)),
        'adminOnly': true,
      },
      {
        'title': 'AI Monitor',
        'icon': Icons.psychology_outlined,
        'screen': const AIDashboardScreen(),
        'adminOnly': true,
      },
      {
        'title': 'Profile',
        'icon': Icons.person_outline,
        'screen': const ProfileScreen(),
        'adminOnly': false,
      },
    ];

    final navItems = allNavItems
        .where((item) => !(item['adminOnly'] as bool) || isAdmin)
        .toList();

    // Clamp index in case role changes shrink the list
    final safeIndex = _selectedIndex.clamp(0, navItems.length - 1);
    final currentTitle = navItems[safeIndex]['title'] as String;
    final currentScreen = navItems[safeIndex]['screen'] as Widget;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(currentTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new chit notifications')),
              );
            },
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: AppTheme.surface,
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary, Color(0xFF4C1D95)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white24,
                child: Text(
                  userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
              accountName: Row(
                children: [
                  Text(
                    userName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 6),
                    const Text('👑', style: TextStyle(fontSize: 14)),
                  ],
                ],
              ),
              accountEmail: Text(
                email,
                style:
                    const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: navItems.length,
                itemBuilder: (ctx, i) {
                  final item = navItems[i];
                  final isSelected = safeIndex == i;
                  return Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withOpacity(0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        item['icon'] as IconData,
                        color: isSelected
                            ? AppTheme.primaryLight
                            : AppTheme.textSecondary,
                      ),
                      title: Text(
                        item['title'] as String,
                        style: TextStyle(
                          color: isSelected
                              ? AppTheme.primaryLight
                              : AppTheme.textPrimary,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 14,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedIndex = i);
                        Navigator.pop(context);
                      },
                    ),
                  );
                },
              ),
            ),
            const Divider(color: AppTheme.border),
            ListTile(
              dense: true,
              leading:
                  const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Log Out',
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                await Supabase.instance.client.auth.signOut();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
      body: currentScreen,
    );
  }
}
