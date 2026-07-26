import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'levels_screen.dart';
import 'settings_screen.dart';
import 'gun_shop_screen.dart';
import 'game/play_game.dart';
import 'sound_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  try {
    await SoundManager.instance.init();
  } catch (_) {}
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'City Hunter',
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
  @override
  void initState() {
    super.initState();
    SoundManager.instance.startMenuMusic();
  }

  Future<void> _resumeMenuMusic() async {
    await SoundManager.instance.refreshSettings();
    await SoundManager.instance.startMenuMusic();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF23303F), Color(0xFF0A0B10)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _MenuButton(
                        icon: Icons.play_arrow_rounded,
                        label: 'PLAY',
                        color: const Color(0xFF1D9E75),
                        onTap: () async {
                          await SoundManager.instance.stopMusic();
                          if (!context.mounted) return;
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const PlayScreen()),
                          );
                          _resumeMenuMusic();
                        }),
                    const SizedBox(height: 16),
                    _MenuButton(
                        icon: Icons.map_rounded,
                        label: 'LEVELS',
                        color: const Color(0xFF2C6FB0),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LevelsScreen()),
                          );
                        }),
                  ],
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text('CITY',
                        style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 5,
                            height: 1.0)),
                    Text('HUNTER',
                        style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFEFA827),
                            letterSpacing: 5,
                            height: 1.0)),
                    SizedBox(height: 12),
                    Text('by Daynix Studio',
                        style: TextStyle(
                            fontSize: 13,
                            color: Colors.white54,
                            letterSpacing: 2)),
                    SizedBox(height: 2),
                    Text('v0.1',
                        style: TextStyle(color: Colors.white38, fontSize: 11)),
                  ],
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _MenuButton(
                        icon: Icons.storefront_rounded,
                        label: 'GUN SHOP',
                        color: const Color(0xFF3C3489),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const GunShopScreen()),
                          );
                        }),
                    const SizedBox(height: 16),
                    _MenuButton(
                        icon: Icons.settings_rounded,
                        label: 'SETTINGS',
                        color: const Color(0xFF44464B),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()),
                          );
                          _resumeMenuMusic();
                        }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MenuButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 24),
        label: Text(
          label,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}