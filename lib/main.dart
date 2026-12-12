import 'package:flutter/material.dart';
import 'screens/add_house_screen.dart';
import 'screens/home_page.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const HousesApp());
}

class HousesApp extends StatelessWidget {
  const HousesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'إدارة العقارات',
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const LoginScreen(),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final GlobalKey<HomePageState> _homeKey = GlobalKey<HomePageState>();
  int _currentIndex = 0;

  void _onHouseAdded() {
    setState(() => _currentIndex = 0);
    _homeKey.currentState?.reloadHouses();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(key: _homeKey),
      AddHouseScreen(onHouseAdded: _onHouseAdded),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 0) {
            _homeKey.currentState?.reloadHouses();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: 'إضافة',
          ),
        ],
      ),
    );
  }
}