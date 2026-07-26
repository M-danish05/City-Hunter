import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool music = true;
  bool sfx = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      music = p.getBool('music') ?? true;
      sfx = p.getBool('sfx') ?? true;
      _loaded = true;
    });
  }

  Future<void> _save(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  void _confirmReset() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B2028),
        title: const Text('Reset Progress?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'All progress (coins, unlocked levels, guns) will be erased. Are you sure?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.remove('unlockedUpto');
              await p.remove('coins');
              await p.remove('ownedGuns');
              await p.remove('equippedGun');
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Progress has been reset'),
                  backgroundColor: Color(0xFF2C2C2A),
                ));
              }
            },
            child:
            const Text('Reset', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0B10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141821),
        foregroundColor: Colors.white,
        title: const Text('SETTINGS',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        centerTitle: true,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Center(
        child: Padding(
          padding:
          const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _toggle(
                      icon: Icons.music_note_rounded,
                      label: 'Music',
                      value: music,
                      onChanged: (v) {
                        setState(() => music = v);
                        _save('music', v);
                      },
                    ),
                    _toggle(
                      icon: Icons.volume_up_rounded,
                      label: 'Sound Effects',
                      value: sfx,
                      onChanged: (v) {
                        setState(() => sfx = v);
                        _save('sfx', v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 30),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _confirmReset,
                      icon: const Icon(Icons.delete_forever_rounded),
                      label: const Text('RESET PROGRESS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7A2E2E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 20),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('City Hunter · by Daynix Studio',
                        style: TextStyle(
                            color: Colors.white38, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2028),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFEFA827)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 16)),
          ),
          Switch(
            value: value,
            activeColor: const Color(0xFF1D9E75),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}