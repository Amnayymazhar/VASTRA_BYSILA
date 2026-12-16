import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';
import 'package:vastra_bysila/shared/utils/pricing.dart';

/// Creates a studio order from details received outside the app.
class AdminOrderFormPage extends ConsumerStatefulWidget {
  const AdminOrderFormPage({super.key});

  @override
  ConsumerState<AdminOrderFormPage> createState() => _AdminOrderFormPageState();
}

class _AdminOrderFormPageState extends ConsumerState<AdminOrderFormPage> {
  final _customerController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _costController = TextEditingController(text: '60');
  final _profitController = TextEditingController(text: '65');

  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 5));
  GarmentSilhouette _silhouette = GarmentSilhouette.tee;
  Uint8List? _imageBytes;
  String? _imageLabel;
  String? _imageMimeType;
  String? _customerError;
  String? _descError;
  bool _saving = false;

  static const List<int> _profitPresets = [40, 65, 80, 100];

  @override
  void dispose() {
    _customerController.dispose();
    _descriptionController.dispose();
    _costController.dispose();
    _profitController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null && mounted) {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageLabel = picked.name;
        _imageMimeType = picked.mimeType;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _deliveryDate = picked);
    }
  }

  Future<void> _submit() async {
    final customer = _customerController.text.trim();
    final desc = _descriptionController.text.trim();
    setState(() {
      _customerError = customer.isEmpty
          ? 'Enter customer name or @handle.'
          : null;
      _descError = desc.length < 4 ? 'Paste or enter order details.' : null;
    });
    if (_customerError != null || _descError != null) return;

    setState(() => _saving = true);
    // A leading @ means the supplied customer name is already a handle.
    final isHandle = customer.startsWith('@');
    final cost = double.tryParse(_costController.text.trim());
    final pct = double.tryParse(_profitController.text.trim());
    if (cost == null ||
        pct == null ||
        cost < 0 ||
        cost > 10000000 ||
        pct < 0 ||
        pct > 1000) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid cost and profit percent.')),
      );
      return;
    }

    String? referencePath;
    try {
      // Manual orders are admin-only; upload an optional reference before saving.
      final user = ref.read(authControllerProvider).valueOrNull;
      if (user == null || !user.isAdmin) {
        throw StateError('Only a signed-in admin can create manual orders.');
      }
      if (_imageBytes != null) {
        referencePath = await ref
            .read(storageRepositoryProvider)
            .uploadOrderReference(
              userId: user.id,
              bytes: _imageBytes!,
              fileName: _imageLabel ?? '',
              contentType: _imageMimeType,
            );
      }
      final order = CustomOrder(
        id: '',
        customerId: 'manual-${DateTime.now().millisecondsSinceEpoch}',
        customerName: isHandle ? customer.substring(1) : customer,
        customerHandle: isHandle ? customer : '@$customer',
        source: OrderSource.instagram,
        productName: 'Custom Studio Piece',
        silhouette: _silhouette,
        size: 'Custom',
        quantity: 1,
        notes: desc,
        status: OrderStatus.pending,
        createdAt: DateTime.now(),
        deliveryDate: _deliveryDate,
        cost: cost,
        profitPercent: pct,
        referenceImagePath: referencePath,
        referenceImageLabel: _imageLabel,
      );

      await ref.read(orderRepositoryProvider).createOrder(order);
      ref.invalidate(adminAllOrdersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Manual studio order created'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (error) {
      final userId = ref.read(authControllerProvider).valueOrNull?.id;
      var message = 'Could not create the order: $error';
      if (referencePath != null && userId != null) {
        try {
          await ref
              .read(storageRepositoryProvider)
              .deleteOrderReference(userId: userId, storagePath: referencePath);
        } catch (cleanupError) {
          message =
              '$message\nCould not remove the uploaded image: $cleanupError';
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _silhouetteLabel(GarmentSilhouette s) {
    switch (s) {
      case GarmentSilhouette.tee:
        return 'Tee';
      case GarmentSilhouette.hoodie:
        return 'Hoodie';
      case GarmentSilhouette.shirt:
        return 'Shirt';
      case GarmentSilhouette.jacket:
        return 'Jacket';
      case GarmentSilhouette.tote:
        return 'Tote';
      case GarmentSilhouette.cap:
        return 'Cap';
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final cost = double.tryParse(_costController.text.trim()) ?? 0;
    final pct = double.tryParse(_profitController.text.trim()) ?? 0;
    final pricing = calculateOrderPricing(cost: cost, profitPercent: pct);
    final stackFields = responsive.isExtraNarrow || responsive.isLargeText;

    Widget formContent = ListView(
      padding: EdgeInsets.fromLTRB(
        responsive.horizontalPadding,
        AppSpacing.sm,
        responsive.horizontalPadding,
        AppSpacing.xl,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                tokens.bannerWarm,
                tokens.bannerWarm.withValues(alpha: 0.55),
              ],
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(
                  Icons.camera_alt_outlined,
                  size: 20,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instagram DM Intake',
                      style: context.textTheme.titleMedium,
                    ),
                    Text(
                      'Log a custom commission directly into the studio queue.',
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          label: 'Customer name or Instagram handle',
          controller: _customerController,
          hint: '@mayalin.studio or Maya Lin',
          errorText: _customerError,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Garment Silhouette', style: context.textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: GarmentSilhouette.values.map((s) {
            final selected = s == _silhouette;
            return InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              onTap: () => setState(() => _silhouette = s),
              child: AnimatedContainer(
                duration: AppMotion.resolve(context, AppMotion.fast),
                curve: AppMotion.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: selected ? tokens.accent : tokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  _silhouetteLabel(s),
                  style: context.textTheme.labelMedium?.copyWith(
                    color: selected ? tokens.onAccent : tokens.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Order description',
          controller: _descriptionController,
          hint: 'Paste DM notes, garment, size, and print placement',
          maxLines: 3,
          errorText: _descError,
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: _pickImage,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSpacing.minTouchTarget),
            foregroundColor: tokens.ink,
            side: BorderSide(color: tokens.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
          icon: const Icon(Icons.upload_file_outlined),
          label: Text(
            _imageLabel ?? 'Attach reference image',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (stackFields) ...[
          AppTextField(
            label: 'Cost',
            controller: _costController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            label: 'Profit %',
            controller: _profitController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
        ] else
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Cost',
                  controller: _costController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppTextField(
                  label: 'Profit %',
                  controller: _profitController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: _profitPresets.map((preset) {
            final active = pct.round() == preset;
            return InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              onTap: () {
                _profitController.text = '$preset';
                setState(() {});
              },
              child: AnimatedContainer(
                duration: AppMotion.resolve(context, AppMotion.fast),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: active ? tokens.accent : tokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  '+$preset% margin',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: active ? tokens.onAccent : tokens.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.bannerWarm,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Selling price', style: context.textTheme.labelMedium),
                  Text(
                    AppFormatters.currency(pricing.sellingPrice),
                    style: context.textTheme.titleLarge,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Net profit', style: context.textTheme.labelMedium),
                  Text(
                    AppFormatters.currency(pricing.profit),
                    style: context.textTheme.titleLarge,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Delivery: ${AppFormatters.shortDate(_deliveryDate)}',
          variant: AppButtonVariant.secondary,
          icon: Icons.calendar_today_outlined,
          onPressed: _pickDate,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Create Order',
          icon: Icons.check_rounded,
          isLoading: _saving,
          onPressed: _submit,
        ),
      ],
    );

    if (animationsEnabled) {
      formContent = formContent
          .animate()
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideY(
            begin: 0.04,
            duration: AppMotion.medium,
            curve: AppMotion.easeOutQuart,
          );
    }

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                  responsive.horizontalPadding,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    IconSquareButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Add Manual Order',
                        style: context.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.minTouchTarget),
                  ],
                ),
              ),
              Expanded(child: formContent),
            ],
          ),
        ),
      ),
    );
  }
}
