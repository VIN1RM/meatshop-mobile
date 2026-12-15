import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/network/api_failure.dart';
import '../../data/repositories/delivery_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../models/order_model.dart';
import 'app_empty_state.dart';
import 'app_surface.dart';
import 'buttons_widget.dart';
import 'customer_order_code_card.dart';
import 'loading_widget.dart';

class CustomerOrderCodePanel extends StatefulWidget {
  const CustomerOrderCodePanel({
    super.key,
    required this.orderId,
    this.dark = false,
  });

  final String orderId;
  final bool dark;

  static Future<void> open(
    BuildContext context,
    String orderId, {
    bool dark = false,
  }) {
    final orders = context.read<OrderRepository>();
    final deliveries = context.read<DeliveryRepository>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: dark ? AppColors.darkSurface : AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MultiProvider(
        providers: [
          Provider<OrderRepository>.value(value: orders),
          Provider<DeliveryRepository>.value(value: deliveries),
        ],
        child: CustomerOrderCodePanel(orderId: orderId, dark: dark),
      ),
    );
  }

  @override
  State<CustomerOrderCodePanel> createState() => _CustomerOrderCodePanelState();
}

class _CustomerOrderCodePanelState extends State<CustomerOrderCodePanel> {
  OrderModel? _order;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool generate = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final orders = context.read<OrderRepository>();
      final current = await orders.get(widget.orderId);
      if (!mounted) return;
      var result = current;
      if (generate && current.canShowCustomerCode) {
        final code = await context.read<DeliveryRepository>().regenerateCode(
          int.parse(widget.orderId),
          pickup: false,
        );
        result = current.copyWith(deliveryCode: code);
      }
      if (mounted) setState(() => _order = result);
    } on ApiFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Não foi possível consultar o código. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final title = order == null
        ? 'Código do pedido'
        : order.isPickup
        ? 'Código de retirada'
        : 'Código de entrega';

    return Theme(
      data: widget.dark
          ? appDarkSurfaceTheme(context)
          : appSurfaceTheme(context),
      child: Builder(
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Pedido #${widget.orderId}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _content(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final order = _order;
    final brightness = widget.dark ? Brightness.dark : Brightness.light;

    if (order == null) {
      if (_busy) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: MeatShopLoader()),
        );
      }
      return AppEmptyState(
        brightness: brightness,
        icon: Icons.error_outline,
        title: 'Não deu pra carregar o código',
        description: _error,
        actionLabel: 'Tentar novamente',
        onAction: _load,
      );
    }

    if (!order.canShowCustomerCode) {
      return AppEmptyState(
        brightness: brightness,
        icon: Icons.lock_outline,
        title: 'Código indisponível',
        description:
            'O código não está disponível para a situação atual deste pedido.',
      );
    }

    final hasCode = RegExp(
      r'^\d{6}$',
    ).hasMatch(order.deliveryCode?.trim() ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomerOrderCodeCard(
          order: order,
          dark: widget.dark,
          showHeader: false,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (!hasCode) ...[
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Gerar código',
            icon: Icons.key,
            isLoading: _busy,
            onPressed: () => _load(generate: true),
          ),
        ],
      ],
    );
  }
}
