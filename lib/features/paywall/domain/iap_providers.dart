import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/services/iap_service.dart';

final iapServiceProvider = Provider<IAPService>((ref) => IAPService());

/// Resolves the App Store / Play Store product details once.
final iapProductProvider = FutureProvider<ProductDetails?>((ref) {
  return ref.watch(iapServiceProvider).queryProduct();
});
