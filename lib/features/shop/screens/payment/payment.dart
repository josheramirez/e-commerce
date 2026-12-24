import 'package:e_commerce/data/repositories/order/order_repository.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/navigation_menu.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

/// Payment of an order in the page of Mercado Pago. The server decides if it was paid.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.orderId, required this.total});

  final String orderId;
  final double total;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final repository = OrderRepository.instance;
  late final AppLifecycleListener lifecycle;

  PaymentStatus status = PaymentStatus.waiting;
  Uri? checkoutUrl;
  String? error;
  bool loading = true;
  bool opened = false;

  @override
  void initState() {
    super.initState();
    // The customer comes back from the page of Mercado Pago
    lifecycle = AppLifecycleListener(onResume: () {
      if (opened) _load(repository.checkPayment);
    });
    _load(repository.startPayment);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load(Future<PaymentInfo> Function(String orderId) ask) async {
    if (loading && checkoutUrl != null) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final info = await ask(widget.orderId);
      if (!mounted) return;
      setState(() {
        status = info.status;
        checkoutUrl = info.checkoutUrl;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // The address is ready before pressing, because browsers block the windows that are opened later
  Future<void> _pay() async {
    opened = true;
    final done = await launchUrl(checkoutUrl!, mode: LaunchMode.inAppBrowserView).catchError((_) => false);
    if (!done && mounted) setState(() => error = 'No se pudo abrir Mercado Pago. Inténtalo de nuevo.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final amount = '\$${NumberFormat.decimalPattern('es_CL').format(widget.total)}';
    final (icon, color, title, text) = switch (status) {
      PaymentStatus.paid => (Iconsax.tick_circle_copy, Colors.green, '¡Pago recibido!', 'Ya estamos preparando tu pedido.'),
      PaymentStatus.pending => (Iconsax.clock_copy, Colors.orange, 'Pago en revisión', 'Mercado Pago está revisando tu pago. No pagues de nuevo: verás el resultado en Mis Pedidos.'),
      PaymentStatus.refunded => (Iconsax.undo_copy, Colors.orange, 'Pago devuelto', 'El dinero de este pedido fue devuelto.'),
      PaymentStatus.rejected => (Iconsax.close_circle_copy, UColors.primary, 'El pago no se completó', 'No se hizo ningún cobro. Puedes intentarlo otra vez.'),
      PaymentStatus.expired => (Iconsax.clock_copy, UColors.primary, 'El pago venció', 'Puedes intentarlo otra vez.'),
      PaymentStatus.waiting => (Iconsax.wallet_2_copy, UColors.primary, 'Tu pedido está listo para pagar', 'Pagarás en la página segura de Mercado Pago. Después vuelve aquí.'),
    };
    final canRetry = status == PaymentStatus.rejected || status == PaymentStatus.expired;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(USizes.defaultSpace),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(icon, size: 72, color: color),
                  const SizedBox(height: USizes.spaceBtwItems),
                  Text(title, style: theme.headlineSmall, textAlign: TextAlign.center),
                  const SizedBox(height: USizes.spaceBtwItems / 2),
                  Text(text, style: theme.bodyMedium, textAlign: TextAlign.center),
                  const SizedBox(height: USizes.spaceBtwItems),
                  Text(amount, style: theme.headlineMedium, textAlign: TextAlign.center),
                  Text('Pedido ${widget.orderId}', style: theme.labelMedium, textAlign: TextAlign.center),
                  const SizedBox(height: USizes.spaceBtwSections),
                  if (error != null) ...[
                    Text(error!, style: theme.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.error), textAlign: TextAlign.center),
                    const SizedBox(height: USizes.spaceBtwItems),
                  ],
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else if (canRetry || (status == PaymentStatus.waiting && checkoutUrl == null))
                    ElevatedButton(onPressed: () => _load(repository.startPayment), child: const Text('Intentar de nuevo'))
                  else if (status == PaymentStatus.waiting) ...[
                    ElevatedButton(onPressed: _pay, child: const Text('Pagar con Mercado Pago')),
                    if (opened) ...[
                      const SizedBox(height: USizes.spaceBtwItems / 2),
                      OutlinedButton(onPressed: () => _load(repository.checkPayment), child: const Text('Ya pagué')),
                    ],
                  ] else if (status == PaymentStatus.pending)
                    OutlinedButton(onPressed: () => _load(repository.checkPayment), child: const Text('Actualizar')),
                  const SizedBox(height: USizes.spaceBtwItems / 2),
                  TextButton(
                    onPressed: () => Get.offAll(() => const NavigationMenu()),
                    child: Text(status == PaymentStatus.waiting || canRetry ? 'Pagar después' : 'Ir al menú'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
