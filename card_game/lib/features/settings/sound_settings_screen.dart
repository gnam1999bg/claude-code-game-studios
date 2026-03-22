import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../shared/services/sound_service.dart';

class SoundSettingsScreen extends ConsumerStatefulWidget {
  const SoundSettingsScreen({super.key});

  @override
  ConsumerState<SoundSettingsScreen> createState() =>
      _SoundSettingsScreenState();
}

class _SoundSettingsScreenState extends ConsumerState<SoundSettingsScreen> {
  late double _masterVolume;
  late double _sfxVolume;
  late double _musicVolume;
  late bool _hapticsEnabled;

  @override
  void initState() {
    super.initState();
    final sound = ref.read(soundServiceProvider);
    _masterVolume = sound.masterVolume;
    _sfxVolume = sound.sfxVolume;
    _musicVolume = sound.musicVolume;
    _hapticsEnabled = sound.hapticsEnabled;
  }

  @override
  Widget build(BuildContext context) {
    final sound = ref.watch(soundServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sound & Haptics'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildVolumeSlider(
            label: 'Master Volume',
            value: _masterVolume,
            icon: Icons.volume_up,
            onChanged: (value) {
              setState(() => _masterVolume = value);
              sound.setMasterVolume(value);
            },
          ),
          const SizedBox(height: 24),
          _buildVolumeSlider(
            label: 'SFX Volume',
            value: _sfxVolume,
            icon: Icons.speaker,
            onChanged: (value) {
              setState(() => _sfxVolume = value);
              sound.setSfxVolume(value);
            },
          ),
          const SizedBox(height: 24),
          _buildVolumeSlider(
            label: 'Music Volume',
            value: _musicVolume,
            icon: Icons.music_note,
            onChanged: (value) {
              setState(() => _musicVolume = value);
              sound.setMusicVolume(value);
            },
          ),
          const SizedBox(height: 32),
          _buildHapticToggle(),
        ],
      ),
    );
  }

  Widget _buildVolumeSlider({
    required String label,
    required double value,
    required IconData icon,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.surface,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withOpacity(0.2),
          ),
          child: Slider(
            value: value,
            min: 0.0,
            max: 1.0,
            divisions: 20,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildHapticToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.vibration, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Haptic Feedback',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch(
            value: _hapticsEnabled,
            activeColor: AppColors.primary,
            onChanged: (value) {
              setState(() => _hapticsEnabled = value);
              ref.read(soundServiceProvider).setHapticsEnabled(value);
            },
          ),
        ],
      ),
    );
  }
}
