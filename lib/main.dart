import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sing_box/sing_box.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:file_picker/file_picker.dart';

const red = Color(0xFFE50925);
const bg = Color(0xFF090909);
const panel = Color(0xFF191919);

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
      title: 'GHERMEZI VPN',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(primary: red),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final vpn = SingBox.instance;
  final input = TextEditingController();

  List<SingBoxServerConfig> servers = [];
  List<SingBoxSubscription> subscriptions = [];

  SingBoxConnectionStatus status =
      SingBoxConnectionStatus.disconnected;

  SingBoxConnectionStats stats =
      SingBoxConnectionStats.empty;

  StreamSubscription? statusListener;
  StreamSubscription? statsListener;

  bool busy = false;
  String error = '';

  bool get connected =>
      status == SingBoxConnectionStatus.connected;

  @override
  void initState() {
    super.initState();

    status = vpn.status;

    statusListener = vpn.watchConnectionStatus().listen((s) {
      if (mounted) setState(() => status = s);
    });

    statsListener = vpn.watchConnectionStats().listen((s) {
      if (mounted) setState(() => stats = s);
    });

    refreshData();
  }

  Future<void> refreshData() async {
    try {
      final s = await vpn.getServerConfigs();
      final subs = await vpn.getSubscriptions();

      if (!mounted) return;

      setState(() {
        servers = s;
        subscriptions = subs;
      });
    } catch (e) {
      showMessage('خطا در دریافت اطلاعات: $e');
    }
  }

  void showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> runAction(
    Future<void> Function() action,
  ) async {
    if (busy) return;

    setState(() {
      busy = true;
      error = '';
    });

    try {
      await action();
    } catch (e) {
      error = e.toString();
      showMessage(error);
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> addInput(String value) async {
    value = value.trim();

    if (value.isEmpty) return;

    await runAction(() async {
      if (value.startsWith('https://') ||
          value.startsWith('http://')) {
        await vpn.addSubscription(
          value,
          name: 'GHERMEZI Subscription',
          autoUpdate: true,
        );
      } else {
        final imported = await vpn.importServerConfigs(value);

        if (imported.isEmpty) {
          throw Exception('کانفیگ قابل شناسایی نیست');
        }
      }

      input.clear();
      await refreshData();
      showMessage('با موفقیت اضافه شد');
    });
  }

  Future<void> addFromFile() async {
    try {
      final file = await FilePicker.pickFile();

      if (file == null) return;

      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes);

      await addInput(content);
    } catch (e) {
      showMessage('خطا در خواندن فایل: $e');
    }
  }

  Future<void> connectServer(
    SingBoxServerConfig server,
  ) async {
    await runAction(() async {
      await vpn.connectToServer(server);
      showMessage('درخواست اتصال انجام شد');
    });
  }

  Future<void> toggleConnection() async {
    await runAction(() async {
      if (connected) {
        await vpn.disconnect();
      } else {
        if (servers.isEmpty) {
          throw Exception('ابتدا یک سرور اضافه کن');
        }

        await vpn.connectToServer(servers.first);
      }
    });
  }

  Future<void> pingServer(
    SingBoxServerConfig server,
  ) async {
    await runAction(() async {
      final result = await vpn.ping(server);
      showMessage('نتیجه پینگ: $result');
    });
  }

  Future<void> renameServer(
    SingBoxServerConfig server,
  ) async {
    final controller = TextEditingController(
      text: server.name,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: const Text('تغییر نام سرور'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('لغو'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim(),
            ),
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    if (name == null || name.isEmpty) return;

    await runAction(() async {
      await vpn.updateServerConfig(
        server.copyWith(name: name),
      );
      await refreshData();
    });
  }

  Future<void> deleteServer(
    SingBoxServerConfig server,
  ) async {
    await runAction(() async {
      await vpn.removeServerConfig(server.id);
      await refreshData();
    });
  }

  Future<void> updateSubscription(
    SingBoxSubscription sub,
  ) async {
    await runAction(() async {
      await vpn.updateSubscription(sub.id);
      await refreshData();
      showMessage('اشتراک به‌روزرسانی شد');
    });
  }

  Future<void> deleteSubscription(
    SingBoxSubscription sub,
  ) async {
    await runAction(() async {
      await vpn.removeSubscription(sub.id);
      await refreshData();
    });
  }

  String bytes(int? value) {
    if (value == null) return '--';

    if (value < 1024) return '$value B';

    if (value < 1024 * 1024) {
      return '${(value / 1024).toStringAsFixed(1)} KB';
    }

    if (value < 1024 * 1024 * 1024) {
      return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(value / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  Widget title(String text) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: red,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: child,
    );
  }

  Widget stat(String label, String value, IconData icon) {
    return Expanded(
      child: card(
        Column(
          children: [
            Icon(icon, color: red),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> scanQr() async {
    final value = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const QrPage(),
      ),
    );

    if (value != null && value.isNotEmpty) {
      await addInput(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        centerTitle: true,
        title: const Text(
          'GHERMEZI VPN',
          style: TextStyle(
            color: red,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        actions: [
          IconButton(
            onPressed: refreshData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            card(
              Column(
                children: [
                  Icon(
                    connected
                        ? Icons.shield
                        : Icons.shield_outlined,
                    color: red,
                    size: 78,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    connected ? 'CONNECTED' : status.name.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    connected ? 'اتصال برقرار است' : 'آماده اتصال',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 190,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: busy ? null : toggleConnection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: red,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        busy
                            ? 'لطفاً صبر کنید'
                            : connected
                                ? 'قطع اتصال'
                                : 'اتصال',
                      ),
                    ),
                  ),
                ],
              ),
            ),

            title('آمار زنده'),

            Row(
              children: [
                stat(
                  'سرعت دانلود',
                  '${bytes(stats.downloadSpeed)}/s',
                  Icons.download,
                ),
                const SizedBox(width: 8),
                stat(
                  'سرعت آپلود',
                  '${bytes(stats.uploadSpeed)}/s',
                  Icons.upload,
                ),
              ],
            ),

            Row(
              children: [
                stat(
                  'دریافت کل',
                  bytes(stats.downloadTotal),
                  Icons.cloud_download,
                ),
                const SizedBox(width: 8),
                stat(
                  'ارسال کل',
                  bytes(stats.uploadTotal),
                  Icons.cloud_upload,
                ),
              ],
            ),

            title('افزودن کانفیگ و اشتراک'),

            TextField(
              controller: input,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'لینک کانفیگ یا آدرس اشتراک',
                filled: true,
                fillColor: panel,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: busy
                        ? null
                        : () => addInput(input.text),
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: scanQr,
                  icon: const Icon(Icons.qr_code_scanner),
                  style: IconButton.styleFrom(
                    backgroundColor: red,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: addFromFile,
                  icon: const Icon(Icons.folder_open),
                  style: IconButton.styleFrom(
                    backgroundColor: red,
                  ),
                ),
              ],
            ),

            title('اشتراک‌ها'),

            if (subscriptions.isEmpty)
              card(const Text('اشتراکی اضافه نشده است')),

            ...subscriptions.map((sub) {
              return card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('سرورها: ${sub.serverCount}'),
                    Text('مصرف: ${bytes(sub.used)}'),
                    Text('حجم کل: ${bytes(sub.total)}'),
                    Text(
                      'انقضا: ${sub.expire?.toLocal().toString().split('.').first ?? '--'}',
                    ),
                    if (sub.lastError != null)
                      Text(
                        sub.lastError!,
                        style: const TextStyle(color: red),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          onPressed: () => updateSubscription(sub),
                          icon: const Icon(Icons.sync, color: red),
                        ),
                        IconButton(
                          onPressed: () => deleteSubscription(sub),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),

            title('سرورها (${servers.length})'),

            if (servers.isEmpty)
              card(const Text('هنوز سروری اضافه نشده است')),

            ...servers.map((server) {
              return card(
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.dns, color: red),
                  title: Text(server.name),
                  subtitle: Text(
                    '${server.protocol.toUpperCase()}  •  '
                    '${server.server}:${server.port}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'connect') {
                        connectServer(server);
                      } else if (action == 'ping') {
                        pingServer(server);
                      } else if (action == 'rename') {
                        renameServer(server);
                      } else if (action == 'delete') {
                        deleteServer(server);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'connect',
                        child: Text('اتصال'),
                      ),
                      PopupMenuItem(
                        value: 'ping',
                        child: Text('تست پینگ'),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Text('تغییر نام'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('حذف'),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 20),

            OutlinedButton.icon(
              onPressed: () => vpn.openVpnSettings(),
              icon: const Icon(Icons.settings),
              label: const Text('تنظیمات VPN اندروید'),
            ),

            if (error.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  error,
                  style: const TextStyle(color: red),
                ),
              ),

            const SizedBox(height: 35),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    statusListener?.cancel();
    statsListener?.cancel();
    input.dispose();
    super.dispose();
  }
}

class QrPage extends StatefulWidget {
  const QrPage({super.key});

  @override
  State<QrPage> createState() => _QrPageState();
}

class _QrPageState extends State<QrPage> {
  bool scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('اسکن QR کانفیگ'),
        backgroundColor: Colors.black,
      ),
      body: MobileScanner(
        onDetect: (capture) {
          if (scanned || capture.barcodes.isEmpty) return;

          final value = capture.barcodes.first.rawValue;

          if (value == null || value.isEmpty) return;

          scanned = true;
          Navigator.pop(context, value);
        },
      ),
    );
  }
}
