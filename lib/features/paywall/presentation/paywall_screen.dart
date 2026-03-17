import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/domain/auth_providers.dart';
import '../domain/iap_providers.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  bool _isPurchasing = false;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(iapServiceProvider)
        .purchaseStream
        .listen(_handlePurchaseUpdate);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _handlePurchaseUpdate(
      List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _finalizePurchase(purchase);
      } else if (purchase.status == PurchaseStatus.error) {
        if (mounted) {
          setState(() {
            _isPurchasing = false;
            _isRestoring = false;
          });
          AppSnackbar.error(
              context, purchase.error?.message ?? 'Purchase failed.');
        }
      } else if (purchase.status == PurchaseStatus.canceled) {
        if (mounted) setState(() => _isPurchasing = false);
      }
    }
  }

  Future<void> _finalizePurchase(PurchaseDetails purchase) async {
    await ref.read(iapServiceProvider).completePurchase(purchase);

    final uid = ref.read(authStateProvider).valueOrNull?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance
          .doc(FirestorePaths.user(uid))
          .update({'isPaid': true});
    }

    if (!mounted) return;
    setState(() {
      _isPurchasing = false;
      _isRestoring = false;
    });

    AppSnackbar.success(
        context, 'Trace unlocked! Drop unlimited memories.');
    Navigator.pop(context);
  }

  Future<void> _onPurchase() async {
    final product = ref.read(iapProductProvider).valueOrNull;
    if (product == null) {
      AppSnackbar.error(
          context, 'Store unavailable. Please try again later.');
      return;
    }
    setState(() => _isPurchasing = true);
    try {
      await ref.read(iapServiceProvider).purchase(product);
    } catch (e) {
      if (mounted) {
        setState(() => _isPurchasing = false);
        AppSnackbar.error(context, 'Could not start purchase.');
      }
    }
  }

  Future<void> _onRestore() async {
    setState(() => _isRestoring = true);
    try {
      await ref.read(iapServiceProvider).restorePurchases();
    } catch (e) {
      if (mounted) {
        setState(() => _isRestoring = false);
        AppSnackbar.error(context, 'Restore failed. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(iapProductProvider);
    final priceLabel = productAsync.valueOrNull?.price ?? '\$2.00';

    return Scaffold(
      backgroundColor: AppColors.parchment,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: AppColors.parchment,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.softYellow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  size: 36,
                  color: AppColors.warmBrown,
                ),
              ),

              const SizedBox(height: 24),

              // Headline
              Text(
                "You've placed\n25 memories.",
                style: GoogleFonts.lora(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.warmBrown,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 12),

              // Subtext
              Text(
                'Unlock unlimited for $priceLabel — forever.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 32),

              // Feature bullets
              ..._features.map(
                (f) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: AppColors.terracotta, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        f,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // Purchase button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isPurchasing || _isRestoring)
                      ? null
                      : _onPurchase,
                  child: _isPurchasing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.parchment,
                          ),
                        )
                      : Text('Unlock Trace — $priceLabel'),
                ),
              ),

              const SizedBox(height: 12),

              // Restore link
              Center(
                child: TextButton(
                  onPressed: (_isPurchasing || _isRestoring)
                      ? null
                      : _onRestore,
                  child: _isRestoring
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.coffeeBrown,
                          ),
                        )
                      : Text(
                          'Restore Purchase',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  static const _features = [
    'Drop unlimited memories',
    'Keep your traces forever',
    'Support independent development',
  ];
}
