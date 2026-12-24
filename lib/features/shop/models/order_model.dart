

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/helpers/helper_functions.dart';
import '../../personalization/models/address_model.dart';
import 'cart_item_model.dart';

class OrderModel{
  final String id;
  final String userId;
  final OrderStatus status;
  final double totalAmount;
  final DateTime orderDate;
  final String paymentMethod;
  final AddressModel? address;
  final DateTime? deliveryDate;
  final List<CartItemModel> items;

  OrderModel({
    required this.id,
    this.userId = '',
    required this.status,
    required this.items,
    required this.totalAmount,
    required this.orderDate,
    this.paymentMethod = 'Paypal',
    this.address,
    this.deliveryDate
  });

  String get formattedOrderDate => HelperFunctions.getFormattedDate(orderDate);

  String get formattedDeliveryDate => deliveryDate != null ? HelperFunctions.getFormattedDate(deliveryDate!) : '';

  String get orderStatusText => status == OrderStatus.delivered
      ? 'Delivered'
      : status == OrderStatus.pending ? 'Pending'
      : status == OrderStatus.processing ? 'Processing'
      : status == OrderStatus.shipped
          ? 'Shipment on the way'
          : 'Processing';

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
        paymentMethod: data['paymentMethod'] ?? '',
        address: data['address'] == null ? null : AddressModel.fromMap(data['address']),
        deliveryDate: (data['deliveryDate'] as Timestamp?)?.toDate(),
        items: [for (final item in data['items'] ?? const []) CartItemModel.fromJson(item)],
    );
  }
}
