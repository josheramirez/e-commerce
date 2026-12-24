import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/widgets/appBar/appbar.dart';
import 'package:e_commerce/features/shop/screens/order/widgets/orders_list.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';

class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: UAppBar(title: Text('Mis Pedidos', style: Theme.of(context).textTheme.headlineSmall),showBackArrow: true,),
      body: PagePadding(
        padding: EdgeInsets.all(USizes.defaultSpace),
        
        // Orders
        child: OrdersListItems(),
        ),
    );
  }
}