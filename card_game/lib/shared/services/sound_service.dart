import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final soundServiceProvider = Provider<SoundService>((ref) {
  return SoundService();
});

class SoundService {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();

  double _masterVolume = 1.0;
  double _sfxVolume = 0.8;
  double _musicVolume = 0.5;
  bool _hapticsEnabled = true;

  double get masterVolume => _masterVolume;
  double get sfxVolume => _sfxVolume;
  double get musicVolume => _musicVolume;
  bool get hapticsEnabled => _hapticsEnabled;

  String? _currentMusic;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _masterVolume = prefs.getDouble('masterVolume') ?? 1.0;
    _sfxVolume = prefs.getDouble('sfxVolume') ?? 0.8;
    _musicVolume = prefs.getDouble('musicVolume') ?? 0.5;
    _hapticsEnabled = prefs.getBool('hapticsEnabled') ?? true;
    _musicPlayer.setReleaseMode(ReleaseMode.loop);
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('masterVolume', _masterVolume);
    await prefs.setDouble('sfxVolume', _sfxVolume);
    await prefs.setDouble('musicVolume', _musicVolume);
    await prefs.setBool('hapticsEnabled', _hapticsEnabled);
  }

  Future<void> setMasterVolume(double value) async {
    _masterVolume = value.clamp(0.0, 1.0);
    await _updateMusicVolume();
    await _savePrefs();
  }

  Future<void> setSfxVolume(double value) async {
    _sfxVolume = value.clamp(0.0, 1.0);
    await _savePrefs();
  }

  Future<void> setMusicVolume(double value) async {
    _musicVolume = value.clamp(0.0, 1.0);
    await _updateMusicVolume();
    await _savePrefs();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    _hapticsEnabled = enabled;
    await _savePrefs();
  }

  double get _effectiveSfxVolume => _masterVolume * _sfxVolume;
  double get _effectiveMusicVolume => _masterVolume * _musicVolume;

  Future<void> _updateMusicVolume() async {
    await _musicPlayer.setVolume(_effectiveMusicVolume);
  }

  Future<void> _playSfx(String assetPath) async {
    if (_effectiveSfxVolume <= 0) return;
    try {
      await _sfxPlayer.setVolume(_effectiveSfxVolume);
      await _sfxPlayer.play(AssetSource(assetPath));
    } catch (_) {
      // Sound file may not exist yet — fail silently
    }
  }

  // --- Sound Effects ---

  Future<void> playPackTap() => _playSfx('sounds/pack_tap.mp3');
  Future<void> playCardFlip() => _playSfx('sounds/card_flip.mp3');
  Future<void> playCommonReveal() => _playSfx('sounds/common_reveal.mp3');
  Future<void> playVipReveal() => _playSfx('sounds/vip_reveal.mp3');
  Future<void> playDiamondReveal() => _playSfx('sounds/diamond_reveal.mp3');
  Future<void> playLegendaryReveal() => _playSfx('sounds/legendary_reveal.mp3');
  Future<void> playUpgradeSuccess() => _playSfx('sounds/upgrade_success.mp3');
  Future<void> playUpgradeFail() => _playSfx('sounds/upgrade_fail.mp3');
  Future<void> playButtonTap() => _playSfx('sounds/button_tap.mp3');
  Future<void> playCoinGain() => _playSfx('sounds/coin_gain.mp3');
  Future<void> playBattleHit() => _playSfx('sounds/battle_hit.mp3');

  // --- Background Music ---

  Future<void> playBackgroundMusic(String screen) async {
    final String assetPath;
    switch (screen) {
      case 'home':
        assetPath = 'music/home_ambient.mp3';
      case 'pack_opening':
        assetPath = 'music/pack_tension.mp3';
      case 'battle':
        assetPath = 'music/battle_combat.mp3';
      default:
        assetPath = 'music/home_ambient.mp3';
    }

    if (_currentMusic == assetPath) return;
    _currentMusic = assetPath;

    try {
      await _musicPlayer.setVolume(_effectiveMusicVolume);
      await _musicPlayer.play(AssetSource(assetPath));
    } catch (_) {
      // Music file may not exist yet — fail silently
    }
  }

  Future<void> stopBackgroundMusic() async {
    _currentMusic = null;
    await _musicPlayer.stop();
  }

  // --- Haptics ---

  void lightTap() {
    if (!_hapticsEnabled) return;
    HapticFeedback.lightImpact();
  }

  void mediumImpact() {
    if (!_hapticsEnabled) return;
    HapticFeedback.mediumImpact();
  }

  void heavyImpact() {
    if (!_hapticsEnabled) return;
    HapticFeedback.heavyImpact();
  }

  void dispose() {
    _sfxPlayer.dispose();
    _musicPlayer.dispose();
  }
}
