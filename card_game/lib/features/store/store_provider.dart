import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/firebase_providers.dart';
import '../../shared/services/functions_service.dart';

/// Static product configuration matching the Cloud Function.
class DiamondProduct {
  final String productId;
  final String label;
  final int baseAmount;
  final int bonusAmount;
  final double price;
  final String? tag;

  const DiamondProduct({
    required this.productId,
    required this.label,
    required this.baseAmount,
    required this.bonusAmount,
    required this.price,
    this.tag,
  });

  int get totalDiamonds => baseAmount + bonusAmount;
}

const List<DiamondProduct> diamondProducts = [
  DiamondProduct(
    productId: 'diamonds_50',
    label: 'Starter',
    baseAmount: 50,
    bonusAmount: 0,
    price: 0.99,
  ),
  DiamondProduct(
    productId: 'diamonds_300',
    label: 'Popular',
    baseAmount: 300,
    bonusAmount: 20,
    price: 4.99,
    tag: 'Most Popular',
  ),
  DiamondProduct(
    productId: 'diamonds_700',
    label: 'Best Value',
    baseAmount: 700,
    bonusAmount: 100,
    price: 9.99,
    tag: 'Best Value',
  ),
  DiamondProduct(
    productId: 'diamonds_1500',
    label: 'Mega',
    baseAmount: 1500,
    bonusAmount: 300,
    price: 19.99,
  ),
  DiamondProduct(
    productId: 'diamonds_4000',
    label: 'Ultimate',
    baseAmount: 4000,
    bonusAmount: 1000,
    price: 49.99,
  ),
];

/// Purchase flow state.
enum PurchaseStatus { idle, purchasing, success, error }

class PurchaseState {
  final PurchaseStatus status;
  final int? diamondsGranted;
  final int? newBalance;
  final String? error;

  const PurchaseState({
    this.status = PurchaseStatus.idle,
    this.diamondsGranted,
    this.newBalance,
    this.error,
  });

  PurchaseState copyWith({
    PurchaseStatus? status,
    int? diamondsGranted,
    int? newBalance,
    String? error,
  }) {
    return PurchaseState(
      status: status ?? this.status,
      diamondsGranted: diamondsGranted ?? this.diamondsGranted,
      newBalance: newBalance ?? this.newBalance,
      error: error,
    );
  }
}

class PurchaseNotifier extends StateNotifier<PurchaseState> {
  final FunctionsService _functionsService;

  PurchaseNotifier(this._functionsService) : super(const PurchaseState());

  /// Initiate a diamond purchase.
  ///
  /// In production, this would first go through `in_app_purchase` to get
  /// a native receipt, then send it to the server for verification.
  Future<void> purchaseDiamonds(String productId) async {
    if (state.status == PurchaseStatus.purchasing) return;
    state = const PurchaseState(status: PurchaseStatus.purchasing);

    try {
      // TODO: Integrate with in_app_purchase package for native IAP flow.
      // For now, call the server verification directly with a stub receipt.
      final platform = 'android'; // Detect from platform in production
      final receipt = 'stub_receipt_${DateTime.now().millisecondsSinceEpoch}';

      final result = await _functionsService.verifyPurchase(
        productId,
        receipt,
        platform,
      );

      state = PurchaseState(
        status: PurchaseStatus.success,
        diamondsGranted: result.diamonds,
        newBalance: result.newBalance,
      );
    } on FunctionsException catch (e) {
      state = PurchaseState(
        status: PurchaseStatus.error,
        error: e.message,
      );
    } catch (e) {
      state = PurchaseState(
        status: PurchaseStatus.error,
        error: e.toString(),
      );
    }
  }

  void reset() {
    state = const PurchaseState();
  }
}

final purchaseProvider =
    StateNotifierProvider<PurchaseNotifier, PurchaseState>((ref) {
  return PurchaseNotifier(ref.watch(functionsServiceProvider));
});
