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

  runApp(const GhermeziVPN());
}

class GhermeziVPN extends StatelessWidget {
  const GhermeziVPN({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GHERMEZI VPN',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF101010),
        colorScheme: const ColorScheme.dark(
          primary: Colors.red,
        ),
      ),
      home: const VPNHome(),
    );
  }
}

class VPNHome extends StatefulWidget {
  const VPNHome({super.key});

  @override
  State<VPNHome> createState() => _VPNHomeState();
}

class _VPNHomeState extends State<VPNHome> {
  final TextEditingController configController =
      TextEditingController();

  bool loading = false;
  String message = 'قطع اتصال';

  Future<void> connectVPN() async {
    final link = configController.text.trim();

    if (link.isEmpty) {
      setState(() => message = 'لینک کانفیگ را وارد کنید');
      return;
    }

    setState(() {
      loading = true;
      message = 'در حال اتصال...';
    });

    try {
      await SingBox.instance.connect(link);

      setState(() {
        message = 'درخواست اتصال ارسال شد';
      });
    } catch (e) {
      setState(() {
        message = 'خطا: $e';
      });
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> disconnectVPN() async {
    try {
      await SingBox.instance.disconnect();

      setState(() {
        message = 'قطع اتصال';
      });
    } catch (e) {
      setState(() {
        message = 'خطا: $e';
      });
    }
  }

  @override
  void dispose() {
    configController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'GHERMEZI VPN',
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.black,
      ),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.shield,
              color: Colors.red,
              size: 95,
            ),

            const SizedBox(height: 25),

            const Text(
              'GHERMEZI VPN',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            TextField(
              controller: configController,
              decoration: InputDecoration(
                hintText: 'لینک کانفیگ را وارد کنید',
                filled: true,
                fillColor: Colors.black,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 25),

            StreamBuilder<SingBoxConnectionStatus>(
              stream: SingBox.instance.watchConnectionStatus(),
              builder: (context, snapshot) {
                final status =
                    snapshot.data?.name ?? 'disconnected';

                return Text(
                  'وضعیت: $status',
                  style: const TextStyle(
                    fontSize: 17,
                    color: Colors.white,
                  ),
                );
              },
            ),

            const SizedBox(height: 12),

            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : connectVPN,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  loading ? 'لطفاً صبر کنید...' : 'اتصال',
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: loading ? null : disconnectVPN,
                child: const Text('قطع اتصال'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
