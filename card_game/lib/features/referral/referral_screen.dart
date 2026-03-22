import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme.dart';
import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/functions_service.dart';

/// Provider that loads or generates the user's referral code.
final referralCodeProvider = FutureProvider<String>((ref) async {
  final result =
      await ref.read(functionsServiceProvider).generateReferralCode();
  return result['referralCode'] as String;
});

/// Provider for user's referral stats from Firestore.
final referralStatsProvider = StreamProvider<_ReferralStats>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const _ReferralStats());

  return firestore.collection('users').doc(user.uid).snapshots().map((snap) {
    if (!snap.exists) return const _ReferralStats();
    final data = snap.data()!;
    return _ReferralStats(
      referralCount: data['referralCount'] as int? ?? 0,
      referredBy: data['referredBy'] as String?,
    );
  });
});

class _ReferralStats {
  final int referralCount;
  final String? referredBy;

  const _ReferralStats({this.referralCount = 0, this.referredBy});

  int get coinsEarned => referralCount * 500;
}

class ReferralScreen extends ConsumerStatefulWidget {
  const ReferralScreen({super.key});

  @override
  ConsumerState<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends ConsumerState<ReferralScreen> {
  final _codeController = TextEditingController();
  bool _applying = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _applyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;
    setState(() => _applying = true);
    try {
      await ref.read(functionsServiceProvider).applyReferral(code);
      if (mounted) {
        _codeController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Referral applied! You earned 500 coins.')),
        );
      }
    } on FunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeAsync = ref.watch(referralCodeProvider);
    final statsAsync = ref.watch(referralStatsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Referrals')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Your referral code
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              children: [
                const Text(
                  'Your Referral Code',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                codeAsync.when(
                  loading: () => const CircularProgressIndicator(),
                  error: (e, _) => Text(
                    'Error: $e',
                    style: const TextStyle(color: AppColors.error),
                  ),
                  data: (code) => GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Code copied!')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            code,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                              letterSpacing: 4,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.copy,
                              color: AppColors.primary, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Share button
                codeAsync.whenOrNull(
                      data: (code) => SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            SharePlus.instance.share(
                              ShareParams(
                                text: 'Join me in Card Game! Use my referral code: $code to get 500 free coins!',
                              ),
                            );
                          },
                          icon: const Icon(Icons.share, size: 18),
                          label: const Text('Share Code'),
                        ),
                      ),
                    ) ??
                    const SizedBox.shrink(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Stats
          statsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (stats) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StatItem(
                      label: 'Referrals',
                      value: '${stats.referralCount} / 20',
                      icon: Icons.people,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: AppColors.textSecondary.withValues(alpha: 0.2),
                  ),
                  Expanded(
                    child: _StatItem(
                      label: 'Coins Earned',
                      value: '${stats.coinsEarned}',
                      icon: Icons.monetization_on,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Enter referral code (only if not yet referred)
          statsAsync.whenOrNull(
                data: (stats) => stats.referredBy == null
                    ? Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Have a referral code?',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _codeController,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    maxLength: 6,
                                    decoration: InputDecoration(
                                      hintText: 'Enter code',
                                      hintStyle: const TextStyle(
                                          color: AppColors.textSecondary),
                                      counterText: '',
                                      filled: true,
                                      fillColor: AppColors.background,
                                      border: OutlineInputBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 12),
                                    ),
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  onPressed: _applying ? null : _applyCode,
                                  child: _applying
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Text('Apply'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: AppColors.success, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Referral code applied',
                              style: TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
              ) ??
              const SizedBox.shrink(),
          const SizedBox(height: 24),
          // How it works
          const Text(
            'How it works',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          _HowItWorksItem(
            number: '1',
            text: 'Share your referral code with friends',
          ),
          _HowItWorksItem(
            number: '2',
            text: 'They enter your code when they join',
          ),
          _HowItWorksItem(
            number: '3',
            text: 'Both of you get 500 coins!',
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _HowItWorksItem extends StatelessWidget {
  final String number;
  final String text;

  const _HowItWorksItem({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppColors.primary.withValues(alpha: 0.2),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
