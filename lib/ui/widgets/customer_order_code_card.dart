import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import 'buttons_widget.dart';

/// Shows only the customer handoff code returned by the authorized order API.
class CustomerOrderCodeCard extends StatelessWidget {
  const CustomerOrderCodeCard({
    super.key,
    required this.order,
    this.dark = false,
    this.onOpen,
    this.showHeader = true,
  });

  final OrderModel order;
  final bool dark;
  final VoidCallback? onOpen;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    if (!order.canShowCustomerCode) return const SizedBox.shrink();

    final code = order.deliveryCode?.trim();
    final available = code != null && RegExp(r'^\d{6}$').hasMatch(code);
    final muted = dark ? Colors.white60 : const Color(0xFF666666);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2E2E2E) : const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.redPrimary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader) ...[
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 14,
                  color: AppColors.redPrimary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.isPickup ? 'CÓDIGO DE RETIRADA' : 'CÓDIGO DE ENTREGA',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Text(
                  '#${order.id}',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (available) ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF383838) : AppColors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SelectableText(
                  code,
                  style: TextStyle(
                    color: dark ? AppColors.white : AppColors.dark,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              order.isPickup
                  ? 'Apresente no balcão somente ao receber seu pedido.'
                  : 'Informe ao entregador somente depois de receber seu pedido.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12, height: 1.4),
            ),
          ] else ...[
            Text(
              'Consulte o código deste pedido ou gere um novo, se necessário.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12, height: 1.4),
            ),
            if (onOpen != null) ...[
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Ver código',
                icon: Icons.key_outlined,
                onPressed: onOpen,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
