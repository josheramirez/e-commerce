

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/helpers/helper_functions.dart';
import '../../personalization/models/address_model.dart';
import 'cart_item_model.dart';

/// State of a payment with Mercado Pago (functions/payment.js)
enum PaymentStatus {
  waiting,
  pending,
  paid,
  rejected,
  expired,
  refunded;

  static PaymentStatus fromName(dynamic name) => values.asNameMap()[name] ?? waiting;
}

class OrderModel{
  final String id;
  final String userId;
  final OrderStatus status;
  final double totalAmount;

  /// Null in the old orders
  final double? shippingCost;
  final DateTime orderDate;
  final String paymentMethod;
  final AddressModel? address;
  final DateTime? deliveryDate;
  final List<CartItemModel> items;

  /// Limit to transfer the money. Null in the old orders, and when it was already paid.
  final DateTime? payBefore;

  /// Null if the order is not paid with Mercado Pago
  final PaymentStatus? payment;

  OrderModel({
    required this.id,
    this.userId = '',
    required this.status,
    required this.items,
    required this.totalAmount,
    required this.orderDate,
    this.paymentMethod = 'Paypal',
    this.address,
    this.deliveryDate,
    this.shippingCost,
    this.payBefore,
    this.payment,
  });

  String get formattedOrderDate => HelperFunctions.getFormattedDate(orderDate);

  String get formattedDeliveryDate => deliveryDate != null ? HelperFunctions.getFormattedDate(deliveryDate!) : '';

  String get orderStatusText => switch (status) {
    OrderStatus.pending => 'Pendiente',
    OrderStatus.processing => 'En preparación',
    OrderStatus.shipped => 'En camino',
    OrderStatus.delivered => 'Entregado',
    OrderStatus.cancelled => 'Cancelado',
  };

  /// Waiting for the transfer of the customer
  bool get awaitsTransfer => status == OrderStatus.pending && paymentMethod == 'Transferencia';

  String? get paymentText => switch (payment) {
    null => awaitsTransfer ? 'Esperando tu transferencia' : null,
    PaymentStatus.waiting || PaymentStatus.expired => 'Sin pagar',
    PaymentStatus.pending => 'Pago en revisión',
    PaymentStatus.paid => 'Pagado',
    PaymentStatus.rejected => 'Pago rechazado',
    PaymentStatus.refunded => 'Pago devuelto',
  };

  bool get canBePaid =>
      status == OrderStatus.pending &&
      const {PaymentStatus.waiting, PaymentStatus.expired, PaymentStatus.rejected}.contains(payment);

  Map<String, dynamic> toJson(){
    return {
      'id': id,
      'userId': userId,
      'status' : status.toString(), // Enum to string
      'totalAmount': totalAmount,
      'orderDate' : orderDate,
      'paymentMethod': paymentMethod,
      'address': address?.toJson(), // convert address model to map
      'deliveryDate': deliveryDate,
      'items': items.map((item) => item.toJson()).toList() // convert CartItemModel to map
    };
  }

  factory OrderModel.fromSnapshot(DocumentSnapshot snapshot){
    final data = snapshot.data() as Map<String, dynamic>;

    return OrderModel(
        id: data['id'] ?? snapshot.id,
        userId: data['userId'] ?? '',
        status: OrderStatus.values.firstWhere(
          (element) => element.toString() == data['status'],
          orElse: () => OrderStatus.pending,
        ),
        totalAmount: (data['totalAmount'] as num? ?? 0).toDouble(),
        orderDate: (data['orderDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
        shippingCost: (data['shippingCost'] as num?)?.toDouble(),
        payBefore: (data['payBefore'] as Timestamp?)?.toDate(),
        paymentMethod: data['paymentMethod'] ?? '',
        address: data['address'] == null ? null : AddressModel.fromMap(data['address']),
        deliveryDate: (data['deliveryDate'] as Timestamp?)?.toDate(),
        items: [for (final item in data['items'] ?? const []) CartItemModel.fromJson(item)],
        payment: data['paymentMethod'] == 'Mercado Pago' ? PaymentStatus.fromName((data['payment'] as Map?)?['status']) : null,
    );
  }
}
