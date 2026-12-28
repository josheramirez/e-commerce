import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_container.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_title_text.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/variation_controller.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/screens/cart/widgets/shipping_estimate.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/features/shop/screens/home/home.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/bottom_add_to_card_widget.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/product_attributes.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/product_detail_image_slider.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/product_price_text.dart';
import 'package:e_commerce/features/shop/screens/product_details/widgets/rating_and_share.dart';
import 'package:e_commerce/features/shop/screens/product_reviews/widgets/product_reviews.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:get/get.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:readmore/readmore.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.product});

  final ProductModel product;

  String toThousandString(String words) => words.replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );

  @override
  Widget build(BuildContext context) {
    final controller = ProductController.intance;
    // Before the widgets that show the quantity are built
    CartController.instance.updateAlreadyAddedProductCount(product);
    final salePercentage = controller.calculateSalePercentage(
      product.price,
      product.salePrice,
    );
    final dark = HelperFunctions.isDarkMode(context);

    final wide = isWideScreen(context);

    // Product Details
    final details = Padding(
        padding: const EdgeInsets.only(
          right: USizes.defaultSpace,
          left: USizes.defaultSpace,
          bottom: USizes.defaultSpace,
        ),
        child: Column(
          children: [
            // Ratting and Share Button
            RatingAndShare(),

            // Product Meta Data
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Sale Tag
                    if (product.salePrice != 0)
                      URoundedContainer(
                        radius: USizes.sm,
                        backgroundColor:  UColors.yellow.withValues(
                        alpha: 0.9,
                      ),
                        padding: EdgeInsets.symmetric(
                          horizontal: USizes.sm,
                          vertical: USizes.xs,
                        ),
                        child: Text(
                          '$salePercentage%',
                          style: Theme.of(context).textTheme.labelLarge!
                              .apply(color: UColors.black),
                        ),
                      ),
                    if (product.salePrice != 0)
                      const SizedBox(width: USizes.spaceBtwItems),

                    // Price
                    if (product.productType ==
                            ProductType.single.toString() &&
                        product.salePrice > 0)
                      Text(
                        '\$${(toThousandString(product.price.toString()))}',
                        // '\$${product.price}',
                        style: Theme.of(context).textTheme.titleSmall!
                            .apply(
                              decoration: TextDecoration.lineThrough,
                            ),
                      ),

                    if (product.productType ==
                            ProductType.single.toString() &&
                        product.salePrice > 0)
                      const SizedBox(width: USizes.spaceBtwItems),

                    ProductPriceText(
                      // price: controller.getProductPrice(product),
                      price: (toThousandString(controller.getProductPrice(product))),
                      isLarge: true,
                    ),
                  ],
                ),
                SizedBox(height: USizes.spaceBtwItems / 1.5),

                //  Title
                ProductTitleText(title: product.title),
                SizedBox(height: USizes.spaceBtwItems / 1.5),

                // Stock Status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  // mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const ProductTitleText(title: "Stock disponible: "),
                    const SizedBox(width: 5),
                    Text(
                      ProductModel.stockLabel(product.totalStock),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: USizes.spaceBtwItems / 2),

                // Brand
                Row(
                  children: [
                    CircularImage(
                      // backgroundColor: Colors.red,
                      image: product.brand != null
                          ? product.brand!.image
                          : '',
                      padding: 0,
                      width: 40,
                      height: 40,
                      overlayColor: dark ? null : null,
                    ),
                    SizedBox(width: 7,),
                    BrandTitleWithLogo(
                      title: product.brand != null
                          ? product.brand!.name
                          : '',
                      brandTextSize: TextSizes.large,
                    ),
                  ],
                ),
                const SizedBox(height: USizes.spaceBtwItems / 2),
              ],
            ),

            // [VARIATION ATTRIBUTES]
            if (product.productType == ProductType.variable.toString())
              ProductsAttributes(product: product),
            if (product.productType == ProductType.variable.toString())
              SizedBox(height: USizes.spaceBtwSections),

            // Shipping cost of the chosen quantity
            ShippingEstimate(items: () {
              final variation = VariationController.instance.selectedVariation.value;
              final chosen = product.productType == ProductType.variable.toString() && variation.id.isNotEmpty;
              final (price, sale) = chosen ? (variation.price, variation.salePrice) : (product.price, product.salePrice);
              return [
                CartItemModel(
                  productId: product.id,
                  quantity: CartController.instance.productQuantityInCart.value,
                  price: (sale > 0 ? sale : price).toDouble(),
                  weight: product.weight,
                ),
              ];
            }),
            SizedBox(height: USizes.spaceBtwItems / 2),

            // [CHECKOUT]
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.to(() => CartScreen()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: UColors.primary, // Button background color
                  foregroundColor: Colors.white, // Text and icon color
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      12.0,
                    ), // Adjust radius here
                  ),
                  fixedSize: const Size.fromHeight(55),
                ),
                child: Text('Ir al Carro'),
              ),
            ),
            SizedBox(height: USizes.spaceBtwItems),

            // Description
            SectionHeading(title: 'Descripción', showActionButton: false),
            SizedBox(height: USizes.spaceBtwItems),
            ReadMoreText(
              product.description ?? '',
              trimLines: 2,
              trimMode: TrimMode.Line,
              trimCollapsedText: 'Mostrar mas',
              trimExpandedText: '  Ocultar',
              moreStyle: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
              lessStyle: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            // SizedBox(height: USizes.spaceBtwSections),

            // [REVIEWS]
            // Divider(),
            // SizedBox(height: USizes.spaceBtwItems),
            // Row(
            //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
            //   children: [
            //     SectionHeading(
            //       title: 'Reviews (199)',
            //       showActionButton: false,
            //     ),
            //     IconButton(
            //       onPressed: () =>
            //           Get.to(() => const ProductReviewsScreen()),
            //       icon: Icon(Iconsax.arrow_right_3_copy, size: 18),
            //     ),
            //   ],
            // ),
            // SizedBox(height: USizes.spaceBtwItems),
          ],
        ),
      );

    return Scaffold(
      // backgroundColor: Colors.red ,
      bottomNavigationBar: wide ? null : BottomAddToCard(product: product),
      body: SafeArea(
        child: SingleChildScrollView(
          child: wide
              // On computers: the photo at the left, the details and the buttons at the right
              ? PagePadding(
                  maxWidth: USizes.pageWidth,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ProductImageSlider(product: product, height: 600)),
                      Expanded(
                        child: Column(
                          children: [
                            const SizedBox(height: USizes.defaultSpace),
                            details,
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(USizes.cardRadiusLg),
                                child: BottomAddToCard(product: product),
                              ),
                            ),
                            const SizedBox(height: USizes.defaultSpace),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    ProductImageSlider(product: product),
                    details,
                  ],
                ),
        ),
      ),
    );
  }
}
