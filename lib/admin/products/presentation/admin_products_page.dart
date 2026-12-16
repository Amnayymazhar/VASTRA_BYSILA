import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

final adminProductsProvider = FutureProvider<List<Product>>((ref) async {
  return ref.read(productRepositoryProvider).getProducts(includeInactive: true);
});

final _adminProductSearchProvider = StateProvider<String>((ref) => '');
final _adminProductCategoryProvider = StateProvider<String>((ref) => 'All');

class AdminProductsPage extends ConsumerWidget {
  const AdminProductsPage({super.key});

  void _openForm(BuildContext context, WidgetRef ref, [Product? existing]) {
    final responsive = AppResponsive.of(context);
    final sheet = _ProductFormSheet(
      existing: existing,
      onSaved: () {
        ref.invalidate(adminProductsProvider);
        ref.invalidate(catalogProductsProvider);
        ref.invalidate(catalogCategoriesProvider);
        ref.invalidate(managedCategoriesProvider);
      },
    );

    if (responsive.isTablet) {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: context.tokens.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: sheet,
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet),
        ),
      ),
      builder: (_) => sheet,
    );
  }

  Future<void> _createCategory(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !context.mounted) return;

    try {
      await ref.read(productRepositoryProvider).createCategory(name);
      ref.invalidate(catalogCategoriesProvider);
      ref.invalidate(managedCategoriesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category saved to Firebase.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create category: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(adminProductsProvider);
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final searchQuery = ref
        .watch(_adminProductSearchProvider)
        .trim()
        .toLowerCase();
    final selectedCategory = ref.watch(_adminProductCategoryProvider);
    final categoryOptions = <String>{
      ...?categoriesAsync.valueOrNull,
      ...?productsAsync.valueOrNull?.map((product) => product.category),
    }.toList();
    categoryOptions.sort();
    final categories = ['All', ...categoryOptions];
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final bottomPad = responsive.isTablet
        ? AppSpacing.xl
        : AppSpacing.floatingNavClearance;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Studio Catalog',
                            style: context.textTheme.headlineMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Manage categories, pricing & catalog visibility',
                            style: context.textTheme.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconSquareButton(
                      icon: Icons.create_new_folder_outlined,
                      tooltip: 'Add category',
                      onPressed: () => _createCategory(context, ref),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconSquareButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Add garment',
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      onPressed: () => _openForm(context, ref),
                    ),
                  ],
                ),
              ),
              // Search bar
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.horizontalPadding,
                ),
                child: TextField(
                  onChanged: (v) =>
                      ref.read(_adminProductSearchProvider.notifier).state = v,
                  decoration: InputDecoration(
                    hintText: 'Search garments or categories...',
                    hintStyle: context.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkSubtle,
                    ),
                    prefixIcon: Icon(Icons.search, color: tokens.inkMuted),
                    filled: true,
                    fillColor: tokens.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      borderSide: BorderSide(color: tokens.ink),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Category pills
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: EdgeInsets.symmetric(
                    horizontal: responsive.horizontalPadding,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final selected = cat == selectedCategory;
                    return InkWell(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      onTap: () =>
                          ref
                                  .read(_adminProductCategoryProvider.notifier)
                                  .state =
                              cat,
                      child: AnimatedContainer(
                        duration: AppMotion.resolve(context, AppMotion.fast),
                        curve: AppMotion.easeOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.accent
                              : tokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          cat,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: selected ? tokens.onAccent : tokens.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              // Products list / grid
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    Widget scrollableMessage(Widget child) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: constraints.maxHeight, child: child),
                      ],
                    );

                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(adminProductsProvider);
                        ref.invalidate(catalogProductsProvider);
                        await Future.wait([
                          ref.read(adminProductsProvider.future),
                          ref.read(catalogProductsProvider.future),
                        ]);
                      },
                      child: productsAsync.when(
                        loading: () => ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: responsive.horizontalPadding,
                          ),
                          itemCount: 4,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, _) => const SkeletonBox(height: 88),
                        ),
                        error: (err, _) => scrollableMessage(
                          EmptyState(
                            icon: Icons.error_outline,
                            title: 'Could not load products',
                            message: err.toString(),
                            actionLabel: 'Retry',
                            onAction: () =>
                                ref.invalidate(adminProductsProvider),
                          ),
                        ),
                        data: (products) {
                          final filtered = products.where((p) {
                            final matchesCat =
                                selectedCategory == 'All' ||
                                p.category.toLowerCase() ==
                                    selectedCategory.toLowerCase();
                            final matchesQuery =
                                searchQuery.isEmpty ||
                                p.name.toLowerCase().contains(searchQuery) ||
                                p.category.toLowerCase().contains(searchQuery);
                            return matchesCat && matchesQuery;
                          }).toList();

                          if (filtered.isEmpty) {
                            return scrollableMessage(
                              EmptyState(
                                icon: Icons.checkroom_outlined,
                                title: 'No matching garments',
                                message: 'Try another category or add a new studio piece.',
                                actionLabel: 'Show All',
                                onAction: () {
                                  ref
                                          .read(
                                            _adminProductCategoryProvider
                                                .notifier,
                                          )
                                          .state =
                                      'All';
                                  ref
                                          .read(
                                            _adminProductSearchProvider
                                                .notifier,
                                          )
                                          .state =
                                      '';
                                },
                              ),
                            );
                          }

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final cols =
                                  constraints.maxWidth >= 1000 &&
                                      !responsive.isLargeText
                                  ? 3
                                  : (constraints.maxWidth >= 680 &&
                                            !responsive.isLargeText
                                        ? 2
                                        : 1);

                              if (cols == 1) {
                                return ListView.separated(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    responsive.horizontalPadding,
                                    AppSpacing.sm,
                                    responsive.horizontalPadding,
                                    bottomPad,
                                  ),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: AppSpacing.sm),
                                  itemBuilder: (context, index) {
                                    final card = _AdminProductCard(
                                      product: filtered[index],
                                      onTap: () => _openForm(
                                        context,
                                        ref,
                                        filtered[index],
                                      ),
                                    );
                                    if (!animationsEnabled || index >= 8) {
                                      return card;
                                    }
                                    return card
                                        .animate(
                                          delay: AppMotion.staggerStep * index,
                                        )
                                        .fadeIn(
                                          duration: AppMotion.medium,
                                          curve: AppMotion.easeOut,
                                        )
                                        .slideY(
                                          begin: 0.05,
                                          duration: AppMotion.medium,
                                          curve: AppMotion.easeOutQuart,
                                        );
                                  },
                                );
                              }

                              return GridView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  responsive.horizontalPadding,
                                  AppSpacing.sm,
                                  responsive.horizontalPadding,
                                  bottomPad,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: cols,
                                      crossAxisSpacing: AppSpacing.md,
                                      mainAxisSpacing: AppSpacing.md,
                                      mainAxisExtent:
                                          132 *
                                          responsive.textScale.clamp(1.0, 1.4),
                                    ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final card = _AdminProductCard(
                                    product: filtered[index],
                                    onTap: () => _openForm(
                                      context,
                                      ref,
                                      filtered[index],
                                    ),
                                  );
                                  if (!animationsEnabled || index >= 9) {
                                    return card;
                                  }
                                  return card
                                      .animate(
                                        delay: AppMotion.staggerStep * index,
                                      )
                                      .fadeIn(
                                        duration: AppMotion.medium,
                                        curve: AppMotion.easeOut,
                                      )
                                      .scale(
                                        begin: const Offset(0.97, 0.97),
                                        duration: AppMotion.medium,
                                        curve: AppMotion.easeOut,
                                      );
                                },
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminProductCard extends StatefulWidget {
  const _AdminProductCard({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  State<_AdminProductCard> createState() => _AdminProductCardState();
}

class _AdminProductCardState extends State<_AdminProductCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final p = widget.product;
    final responsive = AppResponsive.of(context);
    final duration = AppMotion.resolve(context, AppMotion.fast);

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: duration,
      curve: AppMotion.easeOut,
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: tokens.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                if (!responsive.isExtraNarrow) ...[
                  DemoImage(
                    silhouette: p.silhouette,
                    imageAsset: p.imageAsset,
                    size: 64,
                    radius: AppSpacing.radiusMd,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        p.name,
                        style: context.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bannerWarm,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: Text(
                              p.category,
                              style: context.textTheme.labelMedium?.copyWith(
                                color: tokens.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${AppFormatters.compactCurrency(p.basePrice)} · ${p.leadTimeDays}d lead',
                            style: context.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductFormSheet extends ConsumerStatefulWidget {
  const _ProductFormSheet({this.existing, required this.onSaved});

  final Product? existing;
  final VoidCallback onSaved;

  @override
  ConsumerState<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<_ProductFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  late final TextEditingController _leadTimeController;
  late final TextEditingController _badgeController;
  late final TextEditingController _compareAtController;
  String? _selectedCategory;
  late String _audience;
  late GarmentSilhouette _silhouette;
  late List<String> _sizes;
  late bool _isActive;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;
  String? _pickedImageMimeType;
  bool _removeImage = false;
  bool _saving = false;

  static const _availableSizes = [
    'XS',
    'S',
    'M',
    'L',
    'XL',
    'XXL',
    'One Size',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedCategory = widget.existing?.category;
    _priceController = TextEditingController(
      text: widget.existing?.basePrice.toStringAsFixed(0) ?? '48',
    );
    _descController = TextEditingController(
      text: widget.existing?.description ?? '',
    );
    _leadTimeController = TextEditingController(
      text: '${widget.existing?.leadTimeDays ?? 5}',
    );
    _badgeController = TextEditingController(
      text: widget.existing?.badge ?? '',
    );
    _compareAtController = TextEditingController(
      text: widget.existing?.compareAtPrice?.toStringAsFixed(2) ?? '',
    );
    _audience = widget.existing?.audience ?? 'Unisex';
    _silhouette = widget.existing?.silhouette ?? GarmentSilhouette.tee;
    _sizes = List.of(widget.existing?.availableSizes ?? const ['S', 'M', 'L']);
    _isActive = widget.existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _leadTimeController.dispose();
    _badgeController.dispose();
    _compareAtController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImageName = picked.name;
        _pickedImageMimeType = picked.mimeType;
        _removeImage = false;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select image: $error')),
        );
      }
    }
  }

  bool get _hasImage =>
      _pickedImageBytes != null ||
      (!_removeImage && (widget.existing?.imageAsset.isNotEmpty ?? false));

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final category = _selectedCategory?.trim() ?? '';
    final description = _descController.text.trim();
    final price = double.tryParse(_priceController.text.trim());
    final leadTime = int.tryParse(_leadTimeController.text.trim());
    final compareAtText = _compareAtController.text.trim();
    final compareAtPrice = compareAtText.isEmpty
        ? null
        : double.tryParse(compareAtText);
    final badge = _badgeController.text.trim();
    if (name.isEmpty ||
        name.length > 120 ||
        category.isEmpty ||
        category.length > 60 ||
        description.length > 4000 ||
        price == null ||
        !price.isFinite ||
        price <= 0 ||
        price > 1000000 ||
        leadTime == null ||
        leadTime < 1 ||
        leadTime > 365 ||
        _sizes.isEmpty ||
        (compareAtText.isNotEmpty &&
            (compareAtPrice == null ||
                !compareAtPrice.isFinite ||
                compareAtPrice < 0 ||
                compareAtPrice > 1000000)) ||
        badge.length > 60) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check product details, sizes, lead time and prices.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);

    String? uploadedPath;
    var productSaved = false;
    try {
      final admin = ref.read(authControllerProvider).valueOrNull;
      if (admin == null || !admin.isAdmin) {
        throw StateError('A signed-in admin is required to manage products.');
      }
      var imageAsset = _removeImage ? '' : widget.existing?.imageAsset ?? '';
      if (_pickedImageBytes != null) {
        uploadedPath = await ref
            .read(storageRepositoryProvider)
            .uploadProductImage(
              userId: admin.id,
              bytes: _pickedImageBytes!,
              fileName: _pickedImageName ?? '',
              contentType: _pickedImageMimeType,
            );
        imageAsset = uploadedPath;
      }

      final product = Product(
        id: widget.existing?.id ?? '',
        name: name,
        category: category,
        audience: _audience,
        description: description,
        basePrice: price,
        silhouette: _silhouette,
        availableSizes: List.unmodifiable(_sizes),
        leadTimeDays: leadTime,
        imageAsset: imageAsset,
        galleryAssets: _pickedImageBytes != null || _removeImage
            ? const []
            : widget.existing?.galleryAssets ?? const [],
        badge: badge.isEmpty ? null : badge,
        rating: 0,
        reviewCount: 0,
        compareAtPrice: compareAtPrice,
        isActive: _isActive,
      );
      await ref.read(productRepositoryProvider).saveProduct(product);
      productSaved = true;
      widget.onSaved();

      final previousImage = widget.existing?.imageAsset;
      if (_isProductImage(previousImage) &&
          previousImage != imageAsset) {
        try {
          await ref
              .read(storageRepositoryProvider)
              .deleteProductImage(storagePath: previousImage!);
        } catch (cleanupError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Product saved, but the previous image could not be removed: $cleanupError',
                ),
              ),
            );
          }
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      var message = 'Could not save product: $error';
      if (!productSaved && uploadedPath != null) {
        try {
          await ref
              .read(storageRepositoryProvider)
              .deleteProductImage(storagePath: uploadedPath);
        } catch (cleanupError) {
          message = '$message\nCould not remove the uploaded image: $cleanupError';
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _isProductImage(String? path) =>
      path != null && path.startsWith('product-images/');

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final responsive = AppResponsive.of(context);
    final stackFields = responsive.isExtraNarrow || responsive.isLargeText;
    final managedCategoriesAsync = ref.watch(managedCategoriesProvider);
    final managedCategories =
        managedCategoriesAsync.valueOrNull ?? const <String>[];
    final categoryOptions = [...managedCategories];
    final existingCategory = widget.existing?.category;
    if (existingCategory != null && !categoryOptions.contains(existingCategory)) {
      categoryOptions.add(existingCategory);
      categoryOptions.sort();
    }
    final categoryField = DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: categoryOptions.contains(_selectedCategory)
          ? _selectedCategory
          : null,
      decoration: const InputDecoration(labelText: 'Category'),
      hint: Text(
        managedCategoriesAsync.isLoading
            ? 'Loading...'
            : 'Select category',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      items: categoryOptions
          .map(
            (category) => DropdownMenuItem(
              value: category,
              child: Text(
                category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: _saving || categoryOptions.isEmpty
          ? null
          : (category) {
              if (category != null) {
                setState(() => _selectedCategory = category);
              }
            },
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'New Garment' : 'Edit Garment',
              style: context.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(label: 'Name', controller: _nameController),
            const SizedBox(height: AppSpacing.sm),
            if (stackFields) ...[
              categoryField,
              if (managedCategoriesAsync.hasError)
                Text(
                  'Could not load categories: ${managedCategoriesAsync.error}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.tokens.statusAlertFg,
                  ),
                )
              else if (managedCategories.isEmpty && widget.existing == null)
                Text(
                  'Create a category from the Products header first.',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.tokens.inkMuted,
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                label: 'Base price',
                controller: _priceController,
                keyboardType: TextInputType.number,
              ),
            ] else
              Row(
                children: [
                  Expanded(child: categoryField),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AppTextField(
                      label: 'Base price',
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            if (!stackFields && managedCategoriesAsync.hasError)
              Text(
                'Could not load categories: ${managedCategoriesAsync.error}',
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.tokens.statusAlertFg,
                ),
              )
            else if (!stackFields &&
                managedCategories.isEmpty &&
                widget.existing == null)
              Text(
                'Create a category from the Products header first.',
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.tokens.inkMuted,
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Description',
              controller: _descController,
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Available sizes', style: context.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: _availableSizes.map((size) {
                final selected = _sizes.contains(size);
                return FilterChip(
                  label: Text(size),
                  selected: selected,
                  onSelected: _saving
                      ? null
                      : (value) => setState(() {
                          if (value) {
                            _sizes = [..._sizes, size];
                          } else {
                            _sizes = _sizes.where((item) => item != size).toList();
                          }
                        }),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Lead time (days)',
              controller: _leadTimeController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Badge (optional)',
              controller: _badgeController,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Compare-at price (optional)',
              controller: _compareAtController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_hasImage)
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: _pickedImageBytes == null
                        ? DemoImage(
                            silhouette: _silhouette,
                            imageAsset: widget.existing?.imageAsset,
                            size: 72,
                            radius: AppSpacing.radiusMd,
                          )
                        : Image.memory(
                            _pickedImageBytes!,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                          ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _pickedImageName ??
                          (_removeImage ? 'No image selected' : 'Current image'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            _pickedImageBytes = null;
                            _pickedImageName = null;
                            _pickedImageMimeType = null;
                            _removeImage = true;
                          }),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickImage,
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(_hasImage ? 'Replace product image' : 'Upload product image'),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isActive,
              title: const Text('Visible in buyer catalog'),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _isActive = value),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Save Garment',
              icon: Icons.check_rounded,
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
