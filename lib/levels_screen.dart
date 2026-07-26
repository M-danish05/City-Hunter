import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game/play_game.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  int unlockedUpto = 1;
  bool _loaded = false;
  static const int totalLevels = 40;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      unlockedUpto = p.getInt('unlockedUpto') ?? 1;
      _loaded = true;
    });
  }

  Color _worldColor(int level) {
    final w = (level - 1) ~/ 10;
    switch (w) {
      case 0:
        return const Color(0xFFD9A441);
      case 1:
        return const Color(0xFF5B7C99);
      case 2:
        return const Color(0xFF4C8C4A);
      default:
        return const Color(0xFF3A3A55);
    }
  }

  Future<void> _playLevel(int level) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PlayScreen(startLevel: level)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    const double nodeSize = 64;
    const double gapX = 120; // do nodes ke beech horizontal faasla
    const double zig = 70; // upar-neeche ka farq
    final double rowHeight = zig + nodeSize + 40;
    final double totalWidth = 60 + totalLevels * gapX;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0B10),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141821),
        foregroundColor: Colors.white,
        title: const Text('LEVELS',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2)),
        centerTitle: true,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: totalWidth,
            height: rowHeight,
            child: Stack(
              children: [
                // JODNE WALI LINE (chain)
                CustomPaint(
                  size: Size(totalWidth, rowHeight),
                  painter: _ChainPainter(
                    totalLevels: totalLevels,
                    unlockedUpto: unlockedUpto,
                    nodeSize: nodeSize,
                    gapX: gapX,
                    zig: zig,
                  ),
                ),
                // NODES
                ...List.generate(totalLevels, (i) {
                  final level = i + 1;
                  final unlocked = level <= unlockedUpto;
                  final up = i % 2 == 0;
                  final left = 40.0 + i * gapX;
                  final top = up ? 20.0 : (20.0 + zig);
                  return Positioned(
                    left: left,
                    top: top,
                    child: _levelNode(level, unlocked, nodeSize),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _levelNode(int level, bool unlocked, double size) {
    final baseColor = _worldColor(level);
    return GestureDetector(
      onTap: unlocked ? () => _playLevel(level) : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: unlocked ? baseColor : const Color(0xFF23252B),
          border: Border.all(
            color: unlocked ? Colors.white : const Color(0xFF3A3D45),
            width: 3,
          ),
        ),
        child: Center(
          child: unlocked
              ? Text(
            '$level',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          )
              : const Icon(Icons.lock, color: Color(0xFF6A6D75), size: 24),
        ),
      ),
    );
  }
}

class _ChainPainter extends CustomPainter {
  final int totalLevels;
  final int unlockedUpto;
  final double nodeSize;
  final double gapX;
  final double zig;

  _ChainPainter({
    required this.totalLevels,
    required this.unlockedUpto,
    required this.nodeSize,
    required this.gapX,
    required this.zig,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final unlockedPaint = Paint()
      ..color = const Color(0xFF6A7A8C)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    final lockedPaint = Paint()
      ..color = const Color(0xFF2C2F36)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;

    Offset center(int i) {
      final up = i % 2 == 0;
      final left = 40.0 + i * gapX + nodeSize / 2;
      final top = (up ? 20.0 : (20.0 + zig)) + nodeSize / 2;
      return Offset(left, top);
    }

    for (int i = 0; i < totalLevels - 1; i++) {
      final a = center(i);
      final b = center(i + 1);
      // line unlocked tabhi jab dono khule hon
      final bothUnlocked = (i + 1) <= unlockedUpto && (i + 2) <= unlockedUpto;
      canvas.drawLine(a, b, bothUnlocked ? unlockedPaint : lockedPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChainPainter old) =>
      old.unlockedUpto != unlockedUpto;
}