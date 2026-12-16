import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';

/// Confirms a request was received and links the buyer to its status.
class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: tokens.statusDeliveredBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 32,
                  color: tokens.statusDeliveredFg,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Request received',
                style: context.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Request $orderId is in the studio queue. No payment was collected. '
                'The studio will confirm the final details with you.',
                style: context.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Track Order',
                onPressed: () => context.go('/buyer/orders/$orderId'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Back to Catalog',
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go(AppRoutes.buyerCatalog),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
