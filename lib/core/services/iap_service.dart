import 'package:in_app_purchase/in_app_purchase.dart';

class IAPService {
  static const productId = 'trace_unlimited';

  final _iap = InAppPurchase.instance;

  Future<bool> get isAvailable => _iap.isAvailable();

  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  /// Queries the App Store / Play Store for the unlock product.
  /// Returns null if the store is unavailable or the product isn't found.
  Future<ProductDetails?> queryProduct() async {
    if (!await isAvailable) return null;
    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) return null;
    return response.productDetails.first;
  }

  /// Triggers a non-consumable purchase flow.
  Future<bool> purchase(ProductDetails product) {
    final param = PurchaseParam(productDetails: product);
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  /// Restores previous purchases (required by App Store guidelines).
  Future<void> restorePurchases() => _iap.restorePurchases();

  /// Marks a purchase as completed with the platform.
  Future<void> completePurchase(PurchaseDetails purchase) =>
      _iap.completePurchase(purchase);
}
