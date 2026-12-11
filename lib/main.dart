import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:android_remote_pro/android_remote_pro.dart';
import 'package:android_remote_pro/device.dart';

void main() {
  runApp(const SharpRemoteApp());
}

class SharpRemoteApp extends StatelessWidget {
  const SharpRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sharp Remote GB326WJN7',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF090D16),
      ),
      home: const RemoteScreen(),
    );
  }
}

class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key});

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  AndroidRemotePro? _plugin;
  StreamSubscription? _scanSub;
  final Map<String, Device> _devices = {};
  Device? _connectedDevice;
  bool _scanning = false;
  String _statusText = 'اضغط "بحث عن الشاشة" للاتصال بـ SHARP 2K SMART TV';

  // Standard Android KeyEvent codes
  static const Map<String, int> _keyCodes = {
    'POWER': 26,
    'SUBTITLE': 175,
    'PICTURE_MODE': 177,
    '0': 7, '1': 8, '2': 9, '3': 10, '4': 11,
    '5': 12, '6': 13, '7': 14, '8': 15, '9': 16,
    'AD': 222,
    'GUIDE': 172,
    'REWIND': 89,
    'PLAY': 126,
    'FORWARD': 90,
    'EXIT': 4,
    'PAUSE': 127,
    'CH_LIST': 173,
    'INFO': 165,
    'STOP': 86,
    'MENU': 82,
    'BACK': 4,
    'VOICE': 231,
    'HOME': 3,
    'UP': 19,
    'DOWN': 20,
    'LEFT': 21,
    'RIGHT': 22,
    'OK': 23,
    'VOL_UP': 24,
    'VOL_DOWN': 25,
    'SOURCE': 178,
    'MUTE': 164,
    'CH_UP': 166,
    'CH_DOWN': 167,
    'RED': 183,
    'GREEN': 184,
    'YELLOW': 185,
    'BLUE': 186,
  };

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      _plugin = AndroidRemotePro();
      _scanSub = _plugin!.scanStream().listen((raw) {
        if (raw is! Map) return;
        final event = raw['event'];
        if (event == 'found') {
          final device = Device.fromJsonString(raw['device'] as String);
          setState(() {
            _devices[device.name] = device;
            _statusText = 'تم العثور على ${_devices.length} جهاز — اختر شاشتك';
          });
        } else if (event == 'removed') {
          setState(() => _devices.remove(raw['name']));
        }
      }, onError: (e) {
        setState(() => _statusText = 'خطأ في البحث: $e');
      });
    }
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _plugin?.stopScan();
    super.dispose();
  }

  Future<void> _toggleScan() async {
    if (_plugin == null) return;
    if (_scanning) {
      await _plugin!.stopScan();
      setState(() => _scanning = false);
    } else {
      setState(() {
        _devices.clear();
        _scanning = true;
        _statusText = 'جاري البحث عن SHARP 2K SMART TV على نفس الواي فاي...';
      });
      await _plugin!.startScan();
    }
  }

  Future<void> _connectDevice(Device d) async {
    if (_plugin == null) return;
    setState(() => _statusText = 'جاري الاتصال بـ ${d.name}...');
    await _plugin!.connect(d.host, port: d.port);
    setState(() {
      _connectedDevice = d;
      _statusText = 'متصل بـ ${d.name} (${d.host})';
    });
  }

  Future<void> _send(String key) async {
    HapticFeedback.lightImpact();
    if (_plugin == null || _connectedDevice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اتصل بالشاشة أولاً من الشريط العلوي', textDirection: TextDirection.rtl),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    if (key == 'YOUTUBE') {
      await _plugin!.sendKey(241); // KEYCODE_TV_DATA_SERVICE / YouTube
      return;
    }
    if (key == 'NETFLIX') {
      await _plugin!.sendKey(209); // KEYCODE_MUSIC / App shortcut
      return;
    }
    final code = _keyCodes[key];
    if (code != null) {
      await _plugin!.sendKey(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              _buildConnectionHeader(),
              const SizedBox(height: 16),
              _buildRemoteChassis(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionHeader() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _connectedDevice != null ? Icons.tv : Icons.wifi_find,
                color: _connectedDevice != null ? Colors.greenAccent : Colors.lightBlueAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _statusText,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
              ElevatedButton(
                onPressed: _toggleScan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _scanning ? Colors.redAccent : Colors.blueAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: Text(_scanning ? 'إيقاف' : 'بحث', style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (_devices.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _devices.values.map((d) {
                final active = _connectedDevice?.host == d.host;
                return ActionChip(
                  label: Text('${d.name} (${d.host})', style: const TextStyle(fontSize: 11)),
                  backgroundColor: active ? Colors.green.shade800 : const Color(0xFF1F2937),
                  onPressed: () => _connectDevice(d),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteChassis() {
    return Container(
      width: 245,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF282A2F), Color(0xFF1A1C20), Color(0xFF121316)],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF3A3D45)),
        boxShadow: const [
          BoxShadow(color: Colors.black87, blurRadius: 28, offset: Offset(0, 14)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // IR Emitter Dot
          Container(
            width: 34,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 10),

          // Top Row: POWER | Subtitle | TV Mode
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                children: [
                  const Text('POWER', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: Colors.white70)),
                  const SizedBox(height: 3),
                  _circleBtn(32, Colors.red.shade700, const Icon(Icons.power_settings_new, size: 16, color: Colors.white), () => _send('POWER')),
                ],
              ),
              _circleBtn(22, const Color(0xFF2B2E34), const Icon(Icons.subtitles_outlined, size: 12, color: Colors.white70), () => _send('SUBTITLE')),
              _circleBtn(22, const Color(0xFF2B2E34), const Icon(Icons.tv, size: 12, color: Colors.white70), () => _send('PICTURE_MODE')),
            ],
          ),
          const SizedBox(height: 12),

          // Number Pad
          _gridRow(['1', '2', '3']),
          const SizedBox(height: 7),
          _gridRow(['4', '5', '6']),
          const SizedBox(height: 7),
          _gridRow(['7', '8', '9']),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(child: _rectBtn('AD', () => _send('AD'), fontSize: 10)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('0', () => _send('0'), fontSize: 13)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('GUIDE', () => _send('GUIDE'), fontSize: 9)),
            ],
          ),
          const SizedBox(height: 10),

          // Media & Menu Rows
          Row(
            children: [
              Expanded(child: _rectBtn('◀◀\nREVEAL', () => _send('REWIND'), fontSize: 7.5, height: 26)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('▶/\nINDEX', () => _send('PLAY'), fontSize: 7.5, height: 26)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('▶▶\nHOLD', () => _send('FORWARD'), fontSize: 7.5, height: 26)),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(child: _rectBtn('EXIT', () => _send('EXIT'), fontSize: 9)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('❚❚', () => _send('PAUSE'), fontSize: 10)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('CH LIST', () => _send('CH_LIST'), fontSize: 8.5)),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(child: _rectBtn('INFO', () => _send('INFO'), fontSize: 9)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('■', () => _send('STOP'), fontSize: 10)),
              const SizedBox(width: 8),
              Expanded(child: _rectBtn('MENU', () => _send('MENU'), fontSize: 9)),
            ],
          ),
          const SizedBox(height: 10),

          // YouTube & Netflix
          InkWell(
            onTap: () => _send('YOUTUBE'),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF282B30),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 18,
                    height: 13,
                    decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(3)),
                    child: const Icon(Icons.play_arrow, size: 11, color: Colors.white),
                  ),
                  const SizedBox(width: 6),
                  const Text('YouTube', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          InkWell(
            onTap: () => _send('NETFLIX'),
            borderRadius: BorderRadius.circular(7),
            child: Container(
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Text('NETFLIX', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFFE50914), letterSpacing: 1.5)),
            ),
          ),
          const SizedBox(height: 10),

          // BACK | Voice | HOME
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _circleBtn(32, const Color(0xFF2B2E34), const Text('BACK', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold)), () => _send('BACK')),
              InkWell(
                onTap: () => _send('VOICE'),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  width: 46,
                  height: 22,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
                  child: const Icon(Icons.mic, size: 14, color: Colors.blueAccent),
                ),
              ),
              _circleBtn(32, const Color(0xFF2B2E34), const Icon(Icons.home_outlined, size: 16, color: Colors.white), () => _send('HOME')),
            ],
          ),
          const SizedBox(height: 10),

          // D-Pad + OK
          Container(
            width: 136,
            height: 136,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1F2126),
              border: Border.all(color: Colors.white12),
              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(top: 4, child: IconButton(icon: const Icon(Icons.keyboard_arrow_up), onPressed: () => _send('UP'))),
                Positioned(bottom: 4, child: IconButton(icon: const Icon(Icons.keyboard_arrow_down), onPressed: () => _send('DOWN'))),
                Positioned(left: 4, child: IconButton(icon: const Icon(Icons.keyboard_arrow_left), onPressed: () => _send('LEFT'))),
                Positioned(right: 4, child: IconButton(icon: const Icon(Icons.keyboard_arrow_right), onPressed: () => _send('RIGHT'))),
                _circleBtn(52, const Color(0xFF30333A), const Text('OK', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)), () => _send('OK')),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // VOL | SOURCE & MUTE | CH
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _rockerPill('+', 'VOL', '−', () => _send('VOL_UP'), () => _send('VOL_DOWN')),
              Column(
                children: [
                  _rectBtn('SOURCE', () => _send('SOURCE'), fontSize: 7.5, width: 54, height: 22),
                  const SizedBox(height: 16),
                  _circleBtn(30, const Color(0xFF2B2E34), const Icon(Icons.volume_off, size: 14, color: Colors.white), () => _send('MUTE')),
                ],
              ),
              _rockerPill('▲', 'CH', '▼', () => _send('CH_UP'), () => _send('CH_DOWN')),
            ],
          ),
          const SizedBox(height: 14),

          // R G Y B
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _circleBtn(25, Colors.red.shade700, const Text('R', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold)), () => _send('RED')),
              _circleBtn(25, Colors.green.shade700, const Text('G', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold)), () => _send('GREEN')),
              _circleBtn(25, Colors.amber.shade600, const Text('Y', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black)), () => _send('YELLOW')),
              _circleBtn(25, Colors.blue.shade700, const Text('B', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold)), () => _send('BLUE')),
            ],
          ),
          const SizedBox(height: 12),

          const Text('ONE TOUCH', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5, color: Colors.white54)),
          const Text('GB326WJN7', style: TextStyle(fontSize: 8.5, letterSpacing: 1.8, color: Colors.white38)),
        ],
      ),
    );
  }

  Widget _gridRow(List<String> keys) {
    return Row(
      children: [
        Expanded(child: _rectBtn(keys[0], () => _send(keys[0]), fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(child: _rectBtn(keys[1], () => _send(keys[1]), fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(child: _rectBtn(keys[2], () => _send(keys[2]), fontSize: 13)),
      ],
    );
  }

  Widget _rectBtn(String label, VoidCallback onTap, {double fontSize = 11, double height = 26, double? width}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF34373E), Color(0xFF222429)],
          ),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: Colors.white10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: Colors.white, height: 1.05),
        ),
      ),
    );
  }

  Widget _circleBtn(double size, Color color, Widget child, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(color: Colors.white12),
          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: child,
      ),
    );
  }

  Widget _rockerPill(String top, String mid, String bot, VoidCallback onTop, VoidCallback onBot) {
    return Container(
      width: 46,
      height: 78,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF31343B), Color(0xFF202227)],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(onTap: onTop, child: SizedBox(height: 28, width: 46, child: Center(child: Text(top, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))))),
          Text(mid, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white70)),
          InkWell(onTap: onBot, child: SizedBox(height: 28, width: 46, child: Center(child: Text(bot, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))))),
        ],
      ),
    );
  }
}
