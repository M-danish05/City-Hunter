import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SoundManager {
  SoundManager._();
  static final SoundManager instance = SoundManager._();

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _footsteps = AudioPlayer();
  final AudioPlayer _sfx = AudioPlayer();
  final AudioPlayer _enemySfx = AudioPlayer();

  bool musicOn = true;
  bool sfxOn = true;
  bool _walking = false;
  bool _ready = false;

  final AudioContext _ctx = AudioContext(
    android: AudioContextAndroid(
      isSpeakerphoneOn: false,
      stayAwake: false,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gainTransientMayDuck,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
      options: const {},
    ),
  );

  Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      musicOn = p.getBool('music') ?? true;
      sfxOn = p.getBool('sfx') ?? true;

      await _music.setAudioContext(_ctx);
      await _sfx.setAudioContext(_ctx);
      await _footsteps.setAudioContext(_ctx);
      await _enemySfx.setAudioContext(_ctx);

      await _music.setReleaseMode(ReleaseMode.loop);
      await _footsteps.setReleaseMode(ReleaseMode.loop);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> refreshSettings() async {
    try {
      final p = await SharedPreferences.getInstance();
      musicOn = p.getBool('music') ?? true;
      sfxOn = p.getBool('sfx') ?? true;
      if (!musicOn) stopMusic();
    } catch (_) {}
  }

  Future<void> startMenuMusic() async {
    if (!_ready || !musicOn) return;
    try {
      await _music.stop();
      await _music.play(AssetSource('sounds/music.mp3'), volume: 0.6);
    } catch (_) {}
  }

  Future<void> stopMusic() async {
    try {
      await _music.stop();
    } catch (_) {}
  }

  Future<void> startWalk() async {
    if (!_ready || !sfxOn || _walking) return;
    _walking = true;
    try {
      await _footsteps.play(AssetSource('sounds/footstep.mp3'), volume: 0.7);
    } catch (_) {}
  }

  Future<void> stopWalk() async {
    if (!_walking) return;
    _walking = false;
    try {
      await _footsteps.stop();
    } catch (_) {}
  }

  Future<void> playerShoot() async {
    if (!_ready || !sfxOn) return;
    try {
      await _sfx.play(AssetSource('sounds/shoot.mp3'), volume: 0.9);
    } catch (_) {}
  }

  Future<void> enemyShoot() async {
    if (!_ready || !sfxOn) return;
    try {
      await _enemySfx.play(AssetSource('sounds/enemy_shoot.mp3'), volume: 0.35);
    } catch (_) {}
  }
}