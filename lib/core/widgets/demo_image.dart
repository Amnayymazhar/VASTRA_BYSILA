import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/storage_image_provider.dart';

/// Displays a bundled or Storage-backed image, with a garment fallback.
class DemoImage extends ConsumerWidget {
  const DemoImage({
    super.key,
    required this.silhouette,
    this.imageAsset,
    this.size = 120,
    this.width,
    this.height,
    this.backgroundColor,
    this.garmentColor,
    this.radius = AppSpacing.radiusMd,
    this.fit = BoxFit.cover,
  });

  final GarmentSilhouette silhouette;
  final String? imageAsset;
  final double size;
  final double? width;
  final double? height;
  final Color? backgroundColor;
  final Color? garmentColor;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final bg = backgroundColor ?? tokens.surfaceSubtle;
    final fg = garmentColor ?? tokens.ink;
    final w = width ?? size;
    final h = height ?? size;

    final storagePath = _storagePath(imageAsset);
    final image = storagePath == null
        ? _assetImage(imageAsset, fg, w, h)
        : ref.watch(storageImageBytesProvider(storagePath)).when(
            loading: () => _fallback(silhouette, fg, w, h),
            error: (_, _) => _fallback(silhouette, fg, w, h),
            data: (bytes) => Image.memory(
              bytes,
              width: w,
              height: h,
              fit: fit,
              errorBuilder: (_, _, _) => _fallback(silhouette, fg, w, h),
            ),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: w,
        height: h,
        color: bg,
        child: image,
      ),
    );
  }

  String? _storagePath(String? image) {
    if (image == null) return null;
    // These prefixes identify Storage object paths; other values are asset paths.
    if (image.startsWith('supabase:product-images/') ||
        image.startsWith('supabase:order-references/') ||
        image.startsWith('product-images/') ||
        image.startsWith('order-references/')) {
      return image;
    }
    return null;
  }

  Widget _assetImage(
    String? image,
    Color foreground,
    double width,
    double height,
  ) {
    if (image == null || image.isEmpty) {
      return _fallback(silhouette, foreground, width, height);
    }
    return Image.asset(
      image,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) =>
          _fallback(silhouette, foreground, width, height),
    );
  }

  Widget _fallback(
    GarmentSilhouette silhouette,
    Color foreground,
    double width,
    double height,
  ) {
    return _SilhouetteFallback(
      silhouette: silhouette,
      fg: foreground,
      padding: (width < height ? width : height) * 0.2,
    );
  }
}

class _SilhouetteFallback extends StatelessWidget {
  const _SilhouetteFallback({
    required this.silhouette,
    required this.fg,
    required this.padding,
  });

  final GarmentSilhouette silhouette;
  final Color fg;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(padding),
      child: CustomPaint(
        painter: _GarmentPainter(
          silhouette: silhouette,
          fillColor: fg.withValues(alpha: 0.08),
          strokeColor: fg.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}

class _GarmentPainter extends CustomPainter {
  const _GarmentPainter({
    required this.silhouette,
    required this.fillColor,
    required this.strokeColor,
  });

  final GarmentSilhouette silhouette;
  final Color fillColor;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final path = Path();

    switch (silhouette) {
      case GarmentSilhouette.tee:
        path
          ..moveTo(w * 0.34, h * 0.14)
          ..quadraticBezierTo(w * 0.50, h * 0.24, w * 0.66, h * 0.14)
          ..lineTo(w * 0.90, h * 0.28)
          ..lineTo(w * 0.80, h * 0.46)
          ..lineTo(w * 0.70, h * 0.40)
          ..lineTo(w * 0.70, h * 0.88)
          ..lineTo(w * 0.30, h * 0.88)
          ..lineTo(w * 0.30, h * 0.40)
          ..lineTo(w * 0.20, h * 0.46)
          ..lineTo(w * 0.10, h * 0.28)
          ..close();
      case GarmentSilhouette.hoodie:
        path
          ..moveTo(w * 0.34, h * 0.18)
          ..quadraticBezierTo(w * 0.50, h * 0.04, w * 0.66, h * 0.18)
          ..lineTo(w * 0.88, h * 0.30)
          ..lineTo(w * 0.84, h * 0.68)
          ..lineTo(w * 0.72, h * 0.68)
          ..lineTo(w * 0.70, h * 0.42)
          ..lineTo(w * 0.70, h * 0.90)
          ..lineTo(w * 0.30, h * 0.90)
          ..lineTo(w * 0.30, h * 0.42)
          ..lineTo(w * 0.28, h * 0.68)
          ..lineTo(w * 0.16, h * 0.68)
          ..lineTo(w * 0.12, h * 0.30)
          ..close();
      case GarmentSilhouette.jacket:
        path
          ..moveTo(w * 0.36, h * 0.12)
          ..lineTo(w * 0.64, h * 0.12)
          ..lineTo(w * 0.88, h * 0.28)
          ..lineTo(w * 0.84, h * 0.68)
          ..lineTo(w * 0.72, h * 0.68)
          ..lineTo(w * 0.72, h * 0.88)
          ..lineTo(w * 0.28, h * 0.88)
          ..lineTo(w * 0.28, h * 0.68)
          ..lineTo(w * 0.16, h * 0.68)
          ..lineTo(w * 0.12, h * 0.28)
          ..close();
      case GarmentSilhouette.shirt:
        path
          ..moveTo(w * 0.36, h * 0.12)
          ..lineTo(w * 0.50, h * 0.22)
          ..lineTo(w * 0.64, h * 0.12)
          ..lineTo(w * 0.88, h * 0.26)
          ..lineTo(w * 0.82, h * 0.66)
          ..lineTo(w * 0.70, h * 0.66)
          ..lineTo(w * 0.70, h * 0.88)
          ..lineTo(w * 0.30, h * 0.88)
          ..lineTo(w * 0.30, h * 0.66)
          ..lineTo(w * 0.18, h * 0.66)
          ..lineTo(w * 0.12, h * 0.26)
          ..close();
      case GarmentSilhouette.tote:
        path
          ..moveTo(w * 0.24, h * 0.34)
          ..lineTo(w * 0.76, h * 0.34)
          ..lineTo(w * 0.80, h * 0.88)
          ..lineTo(w * 0.20, h * 0.88)
          ..close();
        canvas.drawArc(
          Rect.fromLTWH(w * 0.36, h * 0.12, w * 0.28, h * 0.36),
          3.14,
          3.14,
          false,
          stroke,
        );
      case GarmentSilhouette.cap:
        path
          ..moveTo(w * 0.18, h * 0.62)
          ..quadraticBezierTo(w * 0.20, h * 0.26, w * 0.52, h * 0.26)
          ..quadraticBezierTo(w * 0.76, h * 0.26, w * 0.78, h * 0.62)
          ..lineTo(w * 0.92, h * 0.68)
          ..quadraticBezierTo(w * 0.68, h * 0.74, w * 0.18, h * 0.62)
          ..close();
    }

    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _GarmentPainter oldDelegate) {
    return oldDelegate.silhouette != silhouette ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.strokeColor != strokeColor;
  }
}
