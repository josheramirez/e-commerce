import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/data/services/WhatsAppUtil.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/loaders.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:e_commerce/utils/helpers/formatter.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';

/// What the customer needs to pay an order with a transfer: amount, bank account, limit, and where to send the receipt
class TransferCard extends StatefulWidget {
  const TransferCard({super.key, required this.orderId, required this.total, this.payBefore, this.justMade = false});

  final String orderId;
  final double total;

  /// Null in the old orders, which have no limit
  final DateTime? payBefore;
  final bool justMade;

  @override
  State<TransferCard> createState() => _TransferCardState();
}

class _TransferCardState extends State<TransferCard> {
  late Future<String> info = _load();

  Future<String> _load() => Get.put(OrderRepository()).fetchTransferInfo(widget.orderId);

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    Loaders.customToast(message: message);
  }

  Future<void> _sendReceipt() async {
    final opened = await WhatApputil.openWhatsApp(
      phoneNumber: WhatApputil.ordersPhone,
      message: WhatApputil.receiptMessage(widget.orderId, Formatter.clp(widget.total)),
    );
    if (!opened) Loaders.errorSnackBar(title: 'WhatsApp', message: 'No se pudo abrir WhatsApp. Inténtalo de nuevo.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final limit = widget.payBefore;
    return URoundedContainer(
      showBorder: true,
      padding: const EdgeInsets.all(USizes.md),
      backgroundColor: HelperFunctions.isDarkMode(context) ? UColors.dark : UColors.light,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Datos para transferir', style: theme.titleMedium),
          Row(
            children: [
              Expanded(child: Text(Formatter.clp(widget.total), style: theme.headlineSmall)),
              TextButton.icon(
                onPressed: () => _copy('${widget.total.round()}', 'Monto copiado'),
                icon: const Icon(Iconsax.copy_copy, size: 16),
                label: const Text('Copiar monto'),
              ),
            ],
          ),
          const SizedBox(height: USizes.sm),
          FutureBuilder(
            future: info,
            builder: (_, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (snapshot.hasError) {
                return Column(children: [
                  Text('${snapshot.error}', style: theme.bodyMedium, textAlign: TextAlign.center),
                  TextButton(onPressed: () => setState(() => info = _load()), child: const Text('Intentar de nuevo')),
                ]);
              }
              final text = snapshot.data!;
              if (text.isEmpty) return Text('Escríbenos por WhatsApp y te enviamos los datos de la cuenta.', style: theme.bodyMedium);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SelectableText(text, style: theme.bodyLarge),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _copy(text, 'Datos copiados'),
                      icon: const Icon(Iconsax.copy_copy, size: 16),
                      label: const Text('Copiar datos'),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: USizes.sm),
          if (limit != null || widget.justMade) Text(
            '${limit == null ? 'Tienes 24 horas para transferir.' : 'Transfiere antes del ${DateFormat('dd/MM, HH:mm').format(limit)}.'}'
            ' Si no recibimos el pago, el pedido se cancela.',
            style: theme.bodySmall,
          ),
          const SizedBox(height: USizes.spaceBtwItems),
          ElevatedButton.icon(
            onPressed: _sendReceipt,
            icon: const Icon(Iconsax.message_copy),
            label: const Text('Enviar comprobante por WhatsApp', textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
