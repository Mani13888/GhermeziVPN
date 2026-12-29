import 'package:flutter/material.dart';
import 'package:sing_box/sing_box.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SingBox.instance.initialize(
    const SingBoxOptions(
      android: SingBoxAndroidOptions(
        notificationTitle: 'GHERMEZI VPN',
      ),
    ),
  );

  runApp(const GhermeziApp());
}

class GhermeziApp extends StatelessWidget {
  const GhermeziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF080808),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
        ),
      ),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  final config = TextEditingController();
  bool connected = false;
  bool loading = false;
  int page = 0;

  Future<void> connect() async {
    if (config.text.trim().isEmpty) return;

    setState(() => loading = true);

    try {
      await SingBox.instance.connect(config.text.trim());
      setState(() => connected = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> disconnect() async {
    await SingBox.instance.disconnect();
    if (mounted) setState(() => connected = false);
  }

  @override
  void dispose() {
    config.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: page == 0 ? home() : page == 1 ? servers() : settings(),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF121212),
        indicatorColor: Colors.red.withOpacity(.2),
        selectedIndex: page,
        onDestinationSelected: (v) => setState(() => page = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'خانه',
          ),
          NavigationDestination(
            icon: Icon(Icons.dns_outlined),
            label: 'سرورها',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'تنظیمات',
          ),
        ],
      ),
    );
  }

  Widget home() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const SizedBox(height: 15),
          const Row(
            children: [
              Icon(Icons.shield, color: Colors.red, size: 32),
              SizedBox(width: 10),
              Text(
                'GHERMEZI',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              Spacer(),
              Icon(Icons.more_vert, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 45),
          Container(
            width: 205,
            height: 205,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF151010),
              border: Border.all(color: Colors.red, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(.18),
                  blurRadius: 40,
                ),
              ],
            ),
            child: Icon(
              connected ? Icons.shield : Icons.power_settings_new,
              size: 95,
              color: Colors.red,
            ),
          ),
          const SizedBox(height: 25),
          Text(
            connected ? 'CONNECTED' : 'DISCONNECTED',
            style: TextStyle(
              color: connected ? Colors.green : Colors.red,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 35),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF151515),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SERVER CONFIG',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: config,
                  decoration: InputDecoration(
                    hintText: 'لینک کانفیگ یا اشتراک',
                    filled: true,
                    fillColor: Colors.black,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'پشتیبانی از VLESS / VMess / Trojan / SS',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: loading
                  ? null
                  : connected
                      ? disconnect
                      : connect,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              child: Text(
                loading
                    ? 'PLEASE WAIT'
                    : connected
                        ? 'DISCONNECT'
                        : 'CONNECT',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              statCard('DOWNLOAD', '--'),
              const SizedBox(width: 12),
              statCard('UPLOAD', '--'),
            ],
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF151515),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: Colors.white54)),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget servers() {
    return const Center(
      child: Text(
        'SERVER MANAGER',
        style: TextStyle(
          color: Colors.red,
          fontSize: 23,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget settings() {
    return const Center(
      child: Text(
        'GHERMEZI VPN SETTINGS',
        style: TextStyle(
          color: Colors.red,
          fontSize: 20,
        ),
      ),
    );
  }
}
