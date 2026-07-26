import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../sound_manager.dart';

class PlayScreen extends StatelessWidget {
  final int? startLevel;
  const PlayScreen({super.key, this.startLevel});
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: GameWidget(game: CityHunterGame(startLevel: startLevel)));
  }
}

int gunDamage(String id) {
  switch (id) {
    case 'smg':
      return 18;
    case 'rifle':
      return 28;
    case 'shotgun':
      return 40;
    case 'sniper':
      return 60;
    case 'pistol':
    default:
      return 10;
  }
}

class CityHunterGame extends FlameGame with HasCollisionDetection {
  final int? startLevel;
  CityHunterGame({this.startLevel});

  late Human player;
  int moveDir = 0;
  int coins = 0;
  int levelReward = 0;
  int enemiesLeft = 0;
  int level = 1;
  bool levelDone = false;
  bool gameOver = false;
  double _enemyFireTimer = 0;
  double _touchTimer = 0;
  double groundY = 0;
  double worldWidth = 0;

  int playerGunDamage = 10;
  String equippedGunId = 'pistol';
  final Random _rng = Random();
  final Map<int, ui.Image?> bgImages = {};
  ui.Image? playerSprite;
  ui.Image? enemySprite;

  late HudBar hud;

  @override
  Color backgroundColor() => const Color(0xFF88C0E0);

  double get viewW => size.x;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await SoundManager.instance.refreshSettings();
    await SoundManager.instance.stopMusic();

    try {
      images.prefix = 'assets/';
      bgImages[0] = await images.load('backgrounds/desert.png');
      bgImages[1] = await images.load('backgrounds/city.png');
      bgImages[2] = await images.load('backgrounds/forest.png');
      bgImages[3] = await images.load('backgrounds/night.png');
      playerSprite = await images.load('sprites/player.png');
      enemySprite = await images.load('sprites/enemy.png');
    } catch (_) {}

    final p = await SharedPreferences.getInstance();
    coins = p.getInt('coins') ?? 0;
    level = startLevel ?? (p.getInt('unlockedUpto') ?? 1);
    final equipped = p.getString('equippedGun') ?? 'pistol';
    equippedGunId = equipped;
    playerGunDamage = gunDamage(equipped);
    _buildLevel();
  }

  @override
  void onRemove() {
    SoundManager.instance.stopWalk();
    super.onRemove();
  }

  void _buildLevel() {
    final double w = size.x;
    final double h = size.y;
    groundY = h - 60;
    worldWidth = 4600;

    final worldIndex = ((level - 1) ~/ 10).clamp(0, 3);
    final bg = bgImages[worldIndex];
    if (bg != null) {
      camera.backdrop.add(WorldBackground(bg));
    }

    final segments = [
      [0.0, 900.0],
      [1050.0, 1750.0],
      [1950.0, 2650.0],
      [2850.0, 3550.0],
      [3750.0, worldWidth],
    ];
    for (final s in segments) {
      world.add(GroundBox(
          position: Vector2(s[0], groundY), size: Vector2(s[1] - s[0], 200)));
    }

    final buildings = [
      Vector2(350, groundY - 150), Vector2(650, groundY - 220),
      Vector2(1200, groundY - 160), Vector2(1500, groundY - 230),
      Vector2(2050, groundY - 150), Vector2(2350, groundY - 220),
      Vector2(2950, groundY - 160), Vector2(3250, groundY - 230),
      Vector2(3850, groundY - 150),
    ];
    for (final pf in buildings) {
      world.add(GroundBox(position: pf, size: Vector2(150, 18)));
    }

    player = Human(position: Vector2(90, groundY - 120), isEnemy: false);
    world.add(player);
    camera.follow(player);

    final int eHp = 24 + level * 4;
    final int eDmg = 6 + level * 2;
    int count = 6 + level;
    if (count > 20) count = 20;

    for (int i = 0; i < count; i++) {
      final frac = (i + 1) / (count + 1);
      double x = (frac * (worldWidth - 400) + 200);
      x = _nearestGround(x);
      double y;
      if (i % 2 == 0) {
        final b = _buildingNear(x, buildings);
        x = b.x + 55;
        y = b.y - 64;
      } else {
        y = groundY - 64;
      }
      final e = Human(position: Vector2(x, y), isEnemy: true);
      e.maxHpOverride = eHp;
      e.dmgFromEnemy = eDmg;
      world.add(e);
    }
    enemiesLeft = count;

    hud = HudBar();
    camera.viewport.add(hud);
    camera.viewport.add(MiniMap());

    camera.viewport.add(ControlButton(
        label: '◀', position: Vector2(20, h - 100),
        onDown: () => moveDir = -1, onUp: () { if (moveDir == -1) moveDir = 0; }));
    camera.viewport.add(ControlButton(
        label: '▶', position: Vector2(115, h - 100),
        onDown: () => moveDir = 1, onUp: () { if (moveDir == 1) moveDir = 0; }));
    camera.viewport.add(ControlButton(
        label: '▲', position: Vector2(w - 205, h - 100),
        onDown: () => player.jump(), onUp: () {}));
    camera.viewport.add(ControlButton(
        label: '⦿', position: Vector2(w - 105, h - 100),
        onDown: () => _fire(), onUp: () {}));
  }

  Vector2 _buildingNear(double x, List<Vector2> buildings) {
    Vector2 best = buildings.first;
    double bd = double.infinity;
    for (final b in buildings) {
      final d = (b.x - x).abs();
      if (d < bd) { bd = d; best = b; }
    }
    return best;
  }

  double _nearestGround(double x) {
    final segs = [
      [0.0, 900.0], [1050.0, 1750.0], [1950.0, 2650.0],
      [2850.0, 3550.0], [3750.0, worldWidth],
    ];
    for (final s in segs) {
      if (x >= s[0] + 60 && x <= s[1] - 60) return x;
    }
    double best = 300, bestDist = double.infinity;
    for (final s in segs) {
      final mid = (s[0] + s[1]) / 2;
      final d = (mid - x).abs();
      if (d < bestDist) { bestDist = d; best = mid; }
    }
    return best;
  }

  void _fire() {
    if (levelDone || gameOver) return;
    SoundManager.instance.playerShoot();
    final dir = player.facingRight ? 1.0 : -1.0;
    final start = player.position +
        Vector2(player.facingRight ? player.size.x : 0, 24);
    world.add(Bullet(
        position: start.clone(),
        dir: dir,
        fromEnemy: false,
        damage: playerGunDamage,
        maxRange: viewW * 0.55));
  }

  void enemyKilled() {
    enemiesLeft--;
    if (enemiesLeft <= 0 && !levelDone) {
      levelDone = true;
      SoundManager.instance.stopWalk();
      _onLevelComplete();
    }
  }

  Future<void> _onLevelComplete() async {
    levelReward = 30 + level * 10;
    coins += levelReward;
    final p = await SharedPreferences.getInstance();
    await p.setInt('coins', coins);
    final current = p.getInt('unlockedUpto') ?? 1;
    final newUnlocked = level + 1;
    if (newUnlocked > current && newUnlocked <= 40) {
      await p.setInt('unlockedUpto', newUnlocked);
    }
    camera.viewport.add(
        EndOverlay(win: true, reward: levelReward, total: coins, level: level));
  }

  Future<void> onPlayerDead() async {
    if (gameOver) return;
    gameOver = true;
    SoundManager.instance.stopWalk();
    final p = await SharedPreferences.getInstance();
    await p.setInt('coins', coins);
    camera.viewport.add(
        EndOverlay(win: false, reward: 0, total: coins, level: level));
  }

  void nextLevel() {
    level = (level + 1).clamp(1, 40);
    _reset();
  }

  void restart() => _reset();

  void _reset() {
    levelDone = false;
    gameOver = false;
    moveDir = 0;
    SoundManager.instance.stopWalk();
    world.removeAll(world.children);
    camera.viewport.removeAll(camera.viewport.children);
    camera.backdrop.removeAll(camera.backdrop.children);
    _buildLevel();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (levelDone || gameOver) return;
    player.moveDir = moveDir;

    if (moveDir != 0 && player.onGround) {
      SoundManager.instance.startWalk();
    } else {
      SoundManager.instance.stopWalk();
    }

    if (player.position.y > groundY + 400) {
      player.hp = 0;
      onPlayerDead();
    }

    _enemyFireTimer += dt;
    if (_enemyFireTimer > 1.7) {
      _enemyFireTimer = 0;
      final enemyBulletSpeed = 720.0 + level * 40;
      bool anyEnemyFired = false;
      for (final e in world.children.whereType<Human>()) {
        if (e.isEnemy) {
          final dist = (e.position.x - player.position.x).abs();
          if (dist < viewW * 0.5) {
            final dir = (player.position.x < e.position.x) ? -1.0 : 1.0;
            e.facingRight = dir > 0;
            final start = e.position + Vector2(dir > 0 ? e.size.x : 0, 24);
            world.add(Bullet(
                position: start.clone(),
                dir: dir,
                fromEnemy: true,
                damage: e.dmgFromEnemy,
                maxRange: viewW * 0.7,
                overrideSpeed: enemyBulletSpeed));
            anyEnemyFired = true;
          }
        }
      }
      if (anyEnemyFired) SoundManager.instance.enemyShoot();
    }

    _touchTimer += dt;
    if (_touchTimer > 0.2) {
      _touchTimer = 0;
      for (final e in world.children.whereType<Human>()) {
        if (e.isEnemy) {
          final dx = (e.position.x - player.position.x).abs();
          final dy = (e.position.y - player.position.y).abs();
          if (dx < 36 && dy < 44) {
            player.takeHit(12);
          }
        }
      }
    }
  }
}

// ------------- WORLD BACKGROUND -------------
class WorldBackground extends PositionComponent {
  final ui.Image image;
  WorldBackground(this.image);

  @override
  void render(Canvas canvas) {
    final game = findGame() as CityHunterGame?;
    if (game == null) return;
    final dst = Rect.fromLTWH(0, 0, game.size.x, game.size.y);
    final src = Rect.fromLTWH(
        0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(image, src, dst, Paint());
  }
}

// ------------- HUMAN -------------
class Human extends PositionComponent with CollisionCallbacks {
  final bool isEnemy;
  Human({required Vector2 position, required this.isEnemy})
      : super(position: position, size: Vector2(40, 64), anchor: Anchor.topLeft);

  int moveDir = 0;
  double vy = 0;
  bool onGround = false;
  bool facingRight = true;
  int jumpsLeft = 2;
  int dmgFromEnemy = 8;
  int maxHpOverride = 30;
  late int maxHp;
  late int hp;
  ui.Image? sprite;
  String equippedGun = 'pistol';

  final double speed = 170;
  final double gravity = 1400;
  final double firstJump = 560;
  final double secondJump = 780;

  void jump() {
    if (onGround) {
      vy = -firstJump; onGround = false; jumpsLeft = 1;
    } else if (jumpsLeft > 0) {
      vy = -secondJump; jumpsLeft = 0;
    }
  }

  @override
  Future<void> onLoad() async {
    maxHp = isEnemy ? maxHpOverride : 120;
    hp = maxHp;
    add(RectangleHitbox());
    if (isEnemy) facingRight = false;
    final game = findGame() as CityHunterGame?;
    sprite = isEnemy ? game?.enemySprite : game?.playerSprite;
    if (!isEnemy && game != null) equippedGun = game.equippedGunId;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!isEnemy) {
      final oldX = position.x;
      position.x += moveDir * speed * dt;
      if (moveDir != 0) facingRight = moveDir > 0;

      final game = findGame() as CityHunterGame?;
      if (game != null) {
        for (final e in game.world.children.whereType<Human>()) {
          if (e.isEnemy) {
            final dx = (e.position.x - position.x).abs();
            final dy = (e.position.y - position.y).abs();
            if (dx < 34 && dy < 40) {
              position.x = oldX;
              break;
            }
          }
        }
      }
    }

    vy += gravity * dt;
    position.y += vy * dt;
    onGround = false;
  }

  @override
  void onCollision(Set<Vector2> points, PositionComponent other) {
    super.onCollision(points, other);
    if (other is GroundBox) {
      final bottom = position.y + size.y;
      final top = other.position.y;
      if (vy >= 0 && bottom - vy * 0.02 <= top + 24) {
        position.y = top - size.y;
        vy = 0;
        onGround = true;
        jumpsLeft = 2;
      }
    }
  }

  void takeHit(int d) {
    hp -= d;
    if (hp <= 0) {
      final game = findGame() as CityHunterGame?;
      if (isEnemy) {
        game?.enemyKilled();
        removeFromParent();
      } else {
        hp = 0;
        game?.onPlayerDead();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    const barW = 40.0;
    final ratio = (hp / maxHp).clamp(0.0, 1.0);
    canvas.drawRect(const Rect.fromLTWH(0, -10, barW, 5),
        Paint()..color = const Color(0xFF333333));
    canvas.drawRect(Rect.fromLTWH(0, -10, barW * ratio, 5),
        Paint()..color = (isEnemy ? const Color(0xFFE24B4A) : const Color(0xFF37D67A)));

    final img = sprite;
    canvas.save();
    if (!facingRight) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }

    if (img != null) {
      final src = Rect.fromLTWH(
          0, 0, img.width.toDouble(), img.height.toDouble());
      final dst = Rect.fromLTWH(0, 0, size.x, size.y);
      canvas.drawImageRect(img, src, dst, Paint());
    } else {
      final bodyColor =
      isEnemy ? const Color(0xFF9A3B24) : const Color(0xFF2C5AA0);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(8, 20, 24, 30), const Radius.circular(5)),
          Paint()..color = bodyColor);
    }

    _drawGun(canvas, isEnemy ? 'pistol' : equippedGun);

    canvas.restore();
  }

  void _drawGun(Canvas canvas, String gunId) {
    final body = Paint()..color = const Color(0xFF2A2A2A);
    final handle = Paint()..color = const Color(0xFF4A3218);
    final accent = Paint()..color = const Color(0xFF7A7A7A);
    final hand = Paint()..color = const Color(0xFFE0B48C);

    const double gx = 30;
    const double gy = 42;

    switch (gunId) {
      case 'smg':
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(gx, gy, 22, 6), const Radius.circular(2)), body);
        canvas.drawRect(const Rect.fromLTWH(gx + 4, gy + 6, 5, 8), handle);
        canvas.drawRect(const Rect.fromLTWH(gx + 6, gy - 4, 4, 4), accent);
        break;
      case 'rifle':
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(gx, gy, 34, 5), const Radius.circular(2)), body);
        canvas.drawRect(const Rect.fromLTWH(gx + 4, gy + 5, 5, 9), handle);
        canvas.drawRect(const Rect.fromLTWH(gx + 16, gy + 5, 5, 7), handle);
        break;
      case 'shotgun':
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(gx, gy - 1, 30, 8), const Radius.circular(2)), body);
        canvas.drawRect(const Rect.fromLTWH(gx + 4, gy + 7, 6, 8), handle);
        break;
      case 'sniper':
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(gx, gy + 1, 44, 4), const Radius.circular(2)), body);
        canvas.drawRect(const Rect.fromLTWH(gx + 8, gy - 4, 12, 4), accent);
        canvas.drawRect(const Rect.fromLTWH(gx + 4, gy + 5, 5, 9), handle);
        break;
      case 'pistol':
      default:
        canvas.drawRRect(RRect.fromRectAndRadius(
            const Rect.fromLTWH(gx, gy, 18, 5), const Radius.circular(2)), body);
        canvas.drawRect(const Rect.fromLTWH(gx + 2, gy + 5, 5, 8), handle);
        break;
    }

    canvas.drawCircle(const Offset(gx + 4, gy + 4), 4, hand);
  }
}

// ------------- BULLET -------------
class Bullet extends PositionComponent with CollisionCallbacks {
  final double dir;
  final bool fromEnemy;
  final int damage;
  final double maxRange;
  final double? overrideSpeed;
  double _traveled = 0;

  Bullet({
    required Vector2 position,
    required this.dir,
    required this.fromEnemy,
    required this.damage,
    required this.maxRange,
    this.overrideSpeed,
  }) : super(position: position, size: Vector2(12, 5), anchor: Anchor.topLeft);

  double get speed => overrideSpeed ?? 900;

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    final move = dir * speed * dt;
    position.x += move;
    _traveled += move.abs();
    if (_traveled > maxRange) {
      removeFromParent();
    }
  }

  @override
  void onCollision(Set<Vector2> points, PositionComponent other) {
    super.onCollision(points, other);
    if (other is Human) {
      if (fromEnemy && !other.isEnemy) {
        other.takeHit(damage);
        removeFromParent();
      } else if (!fromEnemy && other.isEnemy) {
        other.takeHit(damage);
        removeFromParent();
      }
    } else if (other is GroundBox) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRect(Offset.zero & size.toSize(),
        Paint()..color = fromEnemy ? const Color(0xFFFF7043) : const Color(0xFFFFE066));
  }
}

// ------------- GROUND -------------
class GroundBox extends PositionComponent {
  GroundBox({required Vector2 position, required Vector2 size})
      : super(position: position, size: size, anchor: Anchor.topLeft);
  final Paint _paint = Paint()..color = const Color(0xFF5A4630);

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  @override
  void render(Canvas canvas) {
    if (size.y > 40) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y),
          Paint()..color = const Color(0xFF4A3826));
      canvas.drawRect(Rect.fromLTWH(0, 0, size.x, 8),
          Paint()..color = const Color(0xFF6E533C));
    } else {
      canvas.drawRect(Offset.zero & size.toSize(), _paint);
    }
  }
}

// ------------- HUD BAR -------------
class HudBar extends PositionComponent {
  @override
  void render(Canvas canvas) {
    final game = findGame() as CityHunterGame?;
    if (game == null) return;

    final ratio = (game.player.hp / game.player.maxHp).clamp(0.0, 1.0);
    canvas.drawRect(const Rect.fromLTWH(14, 14, 160, 18),
        Paint()..color = const Color(0xAA000000));
    canvas.drawRect(Rect.fromLTWH(16, 16, 156 * ratio, 14),
        Paint()..color = const Color(0xFF37D67A));
    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))
        .render(canvas, 'HP ${game.player.hp}', Vector2(20, 17));

    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))
        .render(canvas, 'Level ${game.level}', Vector2(190, 15));
    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))
        .render(canvas, 'Coins: ${game.coins}', Vector2(290, 15));
    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))
        .render(canvas, 'Enemies: ${game.enemiesLeft}', Vector2(420, 15));
  }
}

// ------------- MINI MAP -------------
class MiniMap extends PositionComponent {
  @override
  int get priority => 60;

  @override
  void render(Canvas canvas) {
    final game = findGame() as CityHunterGame?;
    if (game == null) return;

    const double mapW = 200;
    const double mapH = 46;
    final double mapX = game.size.x - mapW - 20;
    const double mapY = 44;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mapX, mapY, mapW, mapH), const Radius.circular(6)),
      Paint()..color = const Color(0xAA000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mapX, mapY, mapW, mapH), const Radius.circular(6)),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final ww = game.worldWidth;
    if (ww <= 0) return;

    double mapPosX(double worldX) =>
        mapX + (worldX / ww).clamp(0.0, 1.0) * mapW;

    final enemyPaint = Paint()..color = const Color(0xFFE24B4A);
    for (final e in game.world.children.whereType<Human>()) {
      if (e.isEnemy) {
        final ex = mapPosX(e.position.x);
        canvas.drawCircle(Offset(ex, mapY + mapH / 2), 3, enemyPaint);
      }
    }

    final px = mapPosX(game.player.position.x);
    canvas.drawCircle(
        Offset(px, mapY + mapH / 2), 4, Paint()..color = const Color(0xFF37D67A));

    TextPaint(style: const TextStyle(color: Colors.white70, fontSize: 9))
        .render(canvas, 'MAP', Vector2(mapX + 4, mapY + 2));
  }
}

// ------------- END OVERLAY -------------
class EndOverlay extends PositionComponent {
  final bool win;
  final int reward;
  final int total;
  final int level;
  EndOverlay({required this.win, required this.reward, required this.total, required this.level});

  @override
  int get priority => 100;

  @override
  Future<void> onLoad() async {
    final game = findGame() as CityHunterGame;
    final w = game.size.x;
    final h = game.size.y;

    if (win) {
      add(GameButton(label: 'NEXT LEVEL', position: Vector2(w / 2 - 240, h / 2 + 45),
          color: const Color(0xFF2C6FB0), onTap: () => game.nextLevel()));
      add(GameButton(label: 'RESTART', position: Vector2(w / 2 - 75, h / 2 + 45),
          color: const Color(0xFF1D9E75), onTap: () => game.restart()));
      add(GameButton(label: 'HOME', position: Vector2(w / 2 + 90, h / 2 + 45),
          color: const Color(0xFF44464B), onTap: () => _goHome(game)));
    } else {
      add(GameButton(label: 'RESTART', position: Vector2(w / 2 - 170, h / 2 + 45),
          color: const Color(0xFF1D9E75), onTap: () => game.restart()));
      add(GameButton(label: 'HOME', position: Vector2(w / 2 + 20, h / 2 + 45),
          color: const Color(0xFF44464B), onTap: () => _goHome(game)));
    }
  }

  void _goHome(CityHunterGame game) {
    final ctx = game.buildContext;
    if (ctx != null) Navigator.of(ctx).pop();
  }

  @override
  void render(Canvas canvas) {
    final game = findGame() as CityHunterGame?;
    if (game == null) return;
    final w = game.size.x;
    final h = game.size.y;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xDD000000));
    TextPaint(style: TextStyle(
        color: win ? const Color(0xFF37D67A) : const Color(0xFFE24B4A),
        fontSize: 38, fontWeight: FontWeight.bold))
        .render(canvas, win ? 'LEVEL $level COMPLETE' : 'GAME OVER',
        Vector2(w / 2, h / 2 - 55), anchor: Anchor.center);
    if (win) {
      TextPaint(style: const TextStyle(color: Color(0xFFEFA827), fontSize: 22, fontWeight: FontWeight.bold))
          .render(canvas, 'Reward: +$reward coins', Vector2(w / 2, h / 2 - 12), anchor: Anchor.center);
    }
    TextPaint(style: const TextStyle(color: Colors.white70, fontSize: 15))
        .render(canvas, 'Total coins: $total', Vector2(w / 2, h / 2 + 16), anchor: Anchor.center);
  }
}

// ------------- GAME BUTTON -------------
class GameButton extends PositionComponent with TapCallbacks {
  final String label;
  final Color color;
  final VoidCallback onTap;
  GameButton({
    required this.label,
    required Vector2 position,
    required this.color,
    required this.onTap,
  }) : super(position: position, size: Vector2(150, 50), anchor: Anchor.topLeft);

  @override
  void onTapDown(TapDownEvent event) => onTap();

  @override
  void render(Canvas canvas) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size.toSize(), const Radius.circular(10)),
        Paint()..color = color);
    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold))
        .render(canvas, label, size / 2, anchor: Anchor.center);
  }
}

// ------------- CONTROL BUTTON -------------
class ControlButton extends PositionComponent with TapCallbacks {
  final String label;
  final VoidCallback onDown;
  final VoidCallback onUp;
  ControlButton({
    required this.label,
    required Vector2 position,
    required this.onDown,
    required this.onUp,
  }) : super(position: position, size: Vector2(80, 80), anchor: Anchor.topLeft);

  final Paint _bg = Paint()..color = const Color(0x55000000);

  @override
  void onTapDown(TapDownEvent event) => onDown();
  @override
  void onTapUp(TapUpEvent event) => onUp();
  @override
  void onTapCancel(TapCancelEvent event) => onUp();

  @override
  void render(Canvas canvas) {
    canvas.drawCircle((size / 2).toOffset(), size.x / 2, _bg);
    TextPaint(style: const TextStyle(color: Colors.white, fontSize: 30))
        .render(canvas, label, size / 2, anchor: Anchor.center);
  }
}