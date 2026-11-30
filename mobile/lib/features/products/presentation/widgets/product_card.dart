import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:stockcheck_mobile/core/theme/app_palette.dart';
import 'package:stockcheck_mobile/core/utils/formatters.dart';
import 'package:stockcheck_mobile/core/widgets/app_card.dart';
import 'package:stockcheck_mobile/core/widgets/state_views.dart';
import 'package:stockcheck_mobile/features/auth/presentation/controllers/auth_controller.dart';
import 'package:stockcheck_mobile/features/products/domain/models/product_model.dart';

/// Catalog row: image, name, quiet stock line and price.
///
/// - Shows purchase price only for ADMINISTRATOR and SUPER_ADMIN roles.
/// - Uses [CachedNetworkImage] for the product image.
class ProductCard extends ConsumerWidget {
  const ProductCard({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final p = context.palette;
    final user = ref.watch(authControllerProvider.select((s) => s.user));

    final canViewPurchasePrice =
        user != null && (user.isAdministrator || user.isSuperAdmin);
    final hasPurchasePrice =
        canViewPurchasePrice && product.purchasePrice != null;

    final meta = [
      if (product.categoryName != null) product.categoryName!,
      if (product.sku != null && product.sku!.isNotEmpty) 'Арт. ${product.sku}',
    ].join(' · ');

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProductImage(imageUrl: product.imageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                _StockLine(product: product),
              ],
            ),
          ),
          if (product.defaultSalePrice != null || hasPurchasePrice) ...[
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (product.defaultSalePrice != null)
                  Text(
                    formatDecimalMoney(product.defaultSalePrice),
                    style: theme.textTheme.titleSmall,
                  ),
                if (hasPurchasePrice)
                  Text(
                    'Закупка: ${formatDecimalMoney(product.purchasePrice)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.imageUrl});

  final String? imageUrl;

  static const double _size = 64;

  /// Signed URLs change on every request; cache by host + path instead.
  String _cacheKey(String url) {
    final uri = Uri.tryParse(url);
    return uri == null ? url : '${uri.host}${uri.path}';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    Widget placeholder(IconData icon) => Container(
      width: _size,
      height: _size,
      color: p.surfaceElevated,
      child: Icon(icon, size: 24, color: p.textSecondary.withValues(alpha: 0.7)),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: imageUrl == null
          ? placeholder(Icons.inventory_2_outlined)
          : CachedNetworkImage(
              imageUrl: imageUrl!,
              cacheKey: _cacheKey(imageUrl!),
              width: _size,
              height: _size,
              fit: BoxFit.cover,
              memCacheWidth: 192,
              fadeInDuration: const Duration(milliseconds: 200),
              placeholder: (context, url) =>
                  const SkeletonBox(width: _size, height: _size, radius: 0),
              errorWidget: (context, url, error) =>
                  placeholder(Icons.broken_image_outlined),
            ),
    );
  }
}

/// Coloured dot + plain text instead of a loud badge.
class _StockLine extends StatelessWidget {
  const _StockLine({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final Color color;
    final String label;
    if (product.isOutOfStock) {
      color = p.error;
      label = 'Нет в наличии';
    } else if (product.isLowStock) {
      color = p.warning;
      label = 'Мало: ${product.quantity} шт.';
    } else {
      color = p.success;
      label = 'В наличии: ${product.quantity} шт.';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
