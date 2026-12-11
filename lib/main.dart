import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';

void main() {
  runApp(const SharpGb326wjn7App());
}

class SharpGb326wjn7App extends StatelessWidget {
  const SharpGb326wjn7App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sharp GB326WJN7 Remote',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.redAccent,
          brightness: Brightness.dark,
        ),
      ),
      home: const Gb326wjn7RemoteScreen(),
    );
  }
}

class Gb326wjn7RemoteScreen extends StatefulWidget {
  const Gb326wjn7RemoteScreen({super.key});

  @override
  State<Gb326wjn7RemoteScreen> createState() => _Gb326wjn7RemoteScreenState();
}

class _Gb326wjn7RemoteScreenState extends State<Gb326wjn7RemoteScreen> {
  final TextEditingController _ipController =
      TextEditingController(text: '192.168.1.50');
  final TextEditingController _portController =
      TextEditingController(text: '5555');

  bool _isSending = false;
  String _statusLog = 'جاهز — أدخل IP الشاشة والمنفذ ثم اضغط أي زر';

  // خريطة أوامر افتراضية لكل زر في ريموت GB326WJN7 (قابلة للتعديل حسب بروتوكول الشاشة)
  final Map<String, String> _keyCommands = {
    'POWER': 'KEY_POWER',
    '1': 'KEY_1',
    '2': 'KEY_2',
    '3': 'KEY_3',
    '4': 'KEY_4',
    '5': 'KEY_5',
    '6': 'KEY_6',
    '7': 'KEY_7',
    '8': 'KEY_8',
    '9': 'KEY_9',
    '0': 'KEY_0',
    'AD': 'KEY_AD',
    'GUIDE': 'KEY_GUIDE',
    'REVEAL': 'KEY_REWIND',
    'INDEX': 'KEY_PLAYPAUSE',
    'HOLD': 'KEY_FASTFORWARD',
    'EXIT': 'KEY_EXIT',
    'PAUSE': 'KEY_PAUSE',
    'STOP': 'KEY_STOP',
    'CH_LIST': 'KEY_CH_LIST',
    'INFO': 'KEY_INFO',
    'MENU': 'KEY_MENU',
    'YOUTUBE': 'APP_YOUTUBE',
    'NETFLIX': 'APP_NETFLIX',
    'MIC': 'KEY_VOICE_ASSIST',
    'BACK': 'KEY_BACK',
    'HOME': 'KEY_HOME',
    'UP': 'KEY_UP',
    'DOWN': 'KEY_DOWN',
    'LEFT': 'KEY_LEFT',
    'RIGHT': 'KEY_RIGHT',
    'OK': 'KEY_OK',
    'VOL_UP': 'KEY_VOLUMEUP',
    'VOL_DOWN': 'KEY_VOLUMEDOWN',
    'SOURCE': 'KEY_SOURCE',
    'MUTE': 'KEY_MUTE',
    'CH_UP': 'KEY_CHANNELUP',
    'CH_DOWN': 'KEY_CHANNELDOWN',
    'RED': 'KEY_RED',
    'GREEN': 'KEY_GREEN',
    'YELLOW': 'KEY_YELLOW',
    'BLUE': 'KEY_BLUE',
  };

  Future<void> _sendKey(String label, String keyId) async {
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim()) ?? 5555;
    final payload = '${_keyCommands[keyId] ?? keyId}\n';

    if (ip.isEmpty) {
      setState(() => _statusLog = 'أدخل عنوان IP الخاص بالشاشة أولاً');
      return;
    }

    setState(() {
      _isSending = true;
      _statusLog = 'إرسال [$label] -> $ip:$port ...';
    });

    Socket? socket;
    try {
      socket = await Socket.connect(
        ip,
        port,
        timeout: const Duration(seconds: 2),
      );
      socket.write(payload);
      await socket.flush();

      final completer = Completer<String>();
      socket.listen(
        (data) {
          if (!completer.isCompleted) {
            completer.complete(String.fromCharCodes(data).trim());
          }
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete('');
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete('');
        },
      );

      final reply = await completer.future.timeout(
        const Duration(milliseconds: 600),
        onTimeout: () => '',
      );

      setState(() {
        _statusLog = reply.isNotEmpty
            ? 'تم [$label] ($payload.trim()) | رد الشاشة: $reply'
            : 'تم إرسال [$label] (${payload.trim()}) إلى $ip:$port';
      });
    } catch (e) {
      setState(() {
        _statusLog = 'فشل إرسال [$label] إلى $ip:$port — تأكد من الشبكة والمنفذ';
      });
    } finally {
      await socket?.close();
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _editCommandDialog(String label, String keyId) async {
    final controller =
        TextEditingController(text: _keyCommands[keyId] ?? keyId);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تخصيص أمر الزر: $label'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'الأمر أو الحمولة المرسلة عبر Wi-Fi',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _keyCommands[keyId] = result;
        _statusLog = 'تم تحديث أمر [$label] إلى: $result';
      });
    }
  }

  Widget _btn(
    String label,
    String keyId, {
    Color? bg,
    Color? fg,
    double height = 46,
    Widget? childWidget,
  }) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg ?? const Color(0xFF262930),
          foregroundColor: fg ?? Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: _isSending ? null : () => _sendKey(label, keyId),
        onLongPress: () => _editCommandDialog(label, keyId),
        child: childWidget ??
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
      ),
    );
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SHARP GB326WJN7 Wi-Fi Remote'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // إعدادات الاتصال بالواي فاي
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _ipController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'IP الشاشة (SHARP 2K SMART TV)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _portController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Port',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'الضغط المطوّل على أي زر يتيح تعديل أمر الإرسال الخاص به — حالة النظام: RTO9.231120.001',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // شريط الحالة
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D24),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Text(
              _statusLog,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 14),

          // صف الطاقة
          Row(
            children: [
              Expanded(
                child: _btn(
                  'POWER',
                  'POWER',
                  bg: Colors.red.shade700,
                  childWidget: const Icon(Icons.power_settings_new),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // لوحة الأرقام 1 - 9 و 0 مع AD و GUIDE
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: [
              _btn('1', '1'),
              _btn('2', '2'),
              _btn('3', '3'),
              _btn('4', '4'),
              _btn('5', '5'),
              _btn('6', '6'),
              _btn('7', '7'),
              _btn('8', '8'),
              _btn('9', '9'),
              _btn('AD', 'AD'),
              _btn('0', '0'),
              _btn('GUIDE', 'GUIDE'),
            ],
          ),
          const SizedBox(height: 10),

          // صف REVEAL / INDEX / HOLD
          Row(
            children: [
              Expanded(child: _btn('<< REVEAL', 'REVEAL')),
              const SizedBox(width: 8),
              Expanded(child: _btn('>|| INDEX', 'INDEX')),
              const SizedBox(width: 8),
              Expanded(child: _btn('>>| HOLD', 'HOLD')),
            ],
          ),
          const SizedBox(height: 8),

          // صف EXIT / PAUSE-STOP / CH LIST
          Row(
            children: [
              Expanded(child: _btn('EXIT', 'EXIT')),
              const SizedBox(width: 8),
              Expanded(child: _btn('II   ■', 'PAUSE')),
              const SizedBox(width: 8),
              Expanded(child: _btn('CH LIST', 'CH_LIST')),
            ],
          ),
          const SizedBox(height: 8),

          // صف INFO / STOP / MENU
          Row(
            children: [
              Expanded(child: _btn('INFO', 'INFO')),
              const SizedBox(width: 8),
              Expanded(child: _btn('■', 'STOP')),
              const SizedBox(width: 8),
              Expanded(child: _btn('MENU', 'MENU')),
            ],
          ),
          const SizedBox(height: 10),

          // أزرار التطبيقات YouTube و NETFLIX
          _btn(
            'YouTube',
            'YOUTUBE',
            bg: const Color(0xFF202227),
            childWidget: const Text(
              '▶ YouTube',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _btn(
            'NETFLIX',
            'NETFLIX',
            bg: const Color(0xFF202227),
            childWidget: const Text(
              'NETFLIX',
              style: TextStyle(
                color: Color(0xFFE50914),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // زر الميكروفون
          _btn(
            'MIC',
            'MIC',
            childWidget: const Icon(Icons.mic, color: Colors.lightBlueAccent),
          ),
          const SizedBox(height: 10),

          // صف BACK و HOME
          Row(
            children: [
              Expanded(child: _btn('BACK', 'BACK')),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  'HOME',
                  'HOME',
                  childWidget: const Icon(Icons.home_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // لوحة الاتجاهات و OK
          Column(
            children: [
              SizedBox(
                width: 110,
                child: _btn(
                  'UP',
                  'UP',
                  childWidget: const Icon(Icons.keyboard_arrow_up),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    child: _btn(
                      'LEFT',
                      'LEFT',
                      childWidget: const Icon(Icons.keyboard_arrow_left),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 90,
                    height: 54,
                    child: _btn(
                      'OK',
                      'OK',
                      bg: const Color(0xFF343944),
                      childWidget: const Text(
                        'OK',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 90,
                    child: _btn(
                      'RIGHT',
                      'RIGHT',
                      childWidget: const Icon(Icons.keyboard_arrow_right),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 110,
                child: _btn(
                  'DOWN',
                  'DOWN',
                  childWidget: const Icon(Icons.keyboard_arrow_down),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // لوحة الصوت والقنوات و SOURCE و MUTE
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _btn('VOL +', 'VOL_UP'),
                    const SizedBox(height: 8),
                    _btn('VOL -', 'VOL_DOWN'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  children: [
                    _btn('SOURCE', 'SOURCE'),
                    const SizedBox(height: 8),
                    _btn(
                      'MUTE',
                      'MUTE',
                      childWidget: const Icon(Icons.volume_off),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  children: [
                    _btn('CH ^', 'CH_UP'),
                    const SizedBox(height: 8),
                    _btn('CH v', 'CH_DOWN'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // الأزرار الملونة R G Y B
          Row(
            children: [
              Expanded(
                child: _btn('R', 'RED', bg: Colors.red.shade600, fg: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  'G',
                  'GREEN',
                  bg: Colors.green.shade600,
                  fg: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  'Y',
                  'YELLOW',
                  bg: Colors.amber.shade600,
                  fg: Colors.black,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _btn(
                  'B',
                  'BLUE',
                  bg: Colors.blue.shade600,
                  fg: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
