import 'package:flutter/material.dart';

import '../models/shop_models.dart';
import 'empty_state.dart';

String priceLabel(int minor, {String currency = 'RSD'}) {
  final digits = (minor ~/ 100).toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  final fraction = minor % 100;
  return fraction == 0
      ? '$grouped $currency'
      : '$grouped,${fraction.toString().padLeft(2, '0')} $currency';
}

String orderStatusLabel(OrderStatus status) => switch (status) {
  OrderStatus.pendingPayment => 'Čeka uplatu',
  OrderStatus.placed => 'Primljena',
  OrderStatus.processing => 'U obradi',
  OrderStatus.shipped => 'Poslata',
  OrderStatus.completed => 'Isporučena',
  OrderStatus.cancelled => 'Otkazana',
};

String dateLabel(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}.';

IconData categoryIcon(String id) => switch (id) {
  'keyboards' => Icons.keyboard_alt_outlined,
  'mice' => Icons.mouse_outlined,
  'headsets' => Icons.headphones_rounded,
  'mats' => Icons.dashboard_customize_outlined,
  _ => Icons.category_outlined,
};

class ShopScaffold extends StatelessWidget {
  const ShopScaffold({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(child: body),
  );
}

class ShopList extends StatelessWidget {
  const ShopList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: children,
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
  );
}

class ShopPanel extends StatelessWidget {
  const ShopPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ShopLoading extends StatelessWidget {
  const ShopLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(32),
    child: Center(
      child: CircularProgressIndicator(semanticsLabel: 'Učitavanje'),
    ),
  );
}

class ShopError extends StatelessWidget {
  const ShopError({super.key, required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline_rounded,
    title: message,
    message: 'Podatke možeš ponovo da učitaš.',
    actionLabel: 'Pokušaj ponovo',
    onAction: retry,
  );
}

class ShopField extends StatelessWidget {
  const ShopField({
    super.key,
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.maxLength,
    this.helperText,
  });

  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final int? maxLength;
  final String? helperText;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    maxLength: maxLength,
    decoration: InputDecoration(
      labelText: label,
      helperText: helperText,
      helperMaxLines: 2,
      errorMaxLines: 3,
    ),
  );
}

class PriceText extends StatelessWidget {
  const PriceText(
    this.amount, {
    super.key,
    this.large = false,
    this.currency = 'RSD',
  });

  final int amount;
  final bool large;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      priceLabel(amount, currency: currency),
      style:
          (large ? theme.textTheme.headlineSmall : theme.textTheme.titleMedium)
              ?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
    );
  }
}

class ProductImage extends StatelessWidget {
  const ProductImage(this.product, {super.key, this.fit = BoxFit.cover});

  final Product product;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final source = product.imageUrl;
    final fallback = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Icon(categoryIcon(product.categoryId), size: 30)),
    );
    if (source == null || source.isEmpty) return fallback;
    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      source,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class QuantitySelector extends StatelessWidget {
  const QuantitySelector({
    super.key,
    required this.quantity,
    required this.maximum,
    required this.onChanged,
  });

  final int quantity;
  final int maximum;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Smanji količinu',
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: onChanged == null || quantity <= 1
            ? null
            : () => onChanged!(quantity - 1),
      ),
      Text('$quantity', semanticsLabel: 'Količina $quantity'),
      IconButton(
        tooltip: 'Povećaj količinu',
        icon: const Icon(Icons.add_circle_outline),
        onPressed: onChanged == null || quantity >= maximum
            ? null
            : () => onChanged!(quantity + 1),
      ),
    ],
  );
}

class StockLabel extends StatelessWidget {
  const StockLabel(this.stock, {super.key});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final available = stock > 0;
    return Text(
      available ? 'Na stanju · $stock' : 'Nema na stanju',
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: available ? scheme.onSurfaceVariant : scheme.error,
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.category,
    required this.onOpen,
    required this.favorite,
    this.onFavorite,
  });

  final Product product;
  final String category;
  final VoidCallback onOpen;
  final bool favorite;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('product-${product.id}'),
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(aspectRatio: 1.25, child: ProductImage(product)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      PriceText(product.priceMinor),
                      const SizedBox(height: 4),
                      StockLabel(product.stock),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onFavorite != null)
          Positioned(
            top: 5,
            right: 5,
            child: IconButton.filledTonal(
              tooltip: favorite ? 'Ukloni iz omiljenog' : 'Dodaj u omiljeno',
              onPressed: onFavorite,
              icon: Icon(
                favorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
              ),
            ),
          ),
      ],
    );
  }
}

class CardsLayout extends StatelessWidget {
  const CardsLayout({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final width = constraints.maxWidth;
      final columns = scale > 1.35 || width < 280 ? 1 : (width >= 620 ? 3 : 2);
      const gap = 12.0;
      final itemWidth = (width - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final card in cards) SizedBox(width: itemWidth, child: card),
        ],
      );
    },
  );
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cancelled = status == OrderStatus.cancelled;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cancelled ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          orderStatusLabel(status),
          style: TextStyle(
            color: cancelled
                ? scheme.onErrorContainer
                : scheme.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}

class ShopEditor extends StatefulWidget {
  const ShopEditor({
    super.key,
    required this.title,
    required this.labels,
    required this.initial,
    required this.validators,
    required this.save,
    required this.numeric,
  });

  final String title;
  final List<String> labels;
  final List<String> initial;
  final List<FormFieldValidator<String>> validators;
  final Future<String?> Function(List<String>) save;
  final bool numeric;

  @override
  State<ShopEditor> createState() => _EditorState();
}

class _EditorState extends State<ShopEditor> {
  final _form = GlobalKey<FormState>();
  late final _fields = [
    for (final value in widget.initial) TextEditingController(text: value),
  ];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.save(
      _fields.map((field) => field.text).toList(),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            ShopField(
              label: widget.labels[i],
              controller: _fields[i],
              validator: widget.validators[i],
              keyboardType: widget.numeric
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : null,
              textInputAction: i == _fields.length - 1
                  ? TextInputAction.done
                  : TextInputAction.next,
            ),
          ],
          if (_error case final String message) ...[
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.of(context).pop(),
        child: const Text('Otkaži'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: const Text('Sačuvaj'),
      ),
    ],
  );
}
