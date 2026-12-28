import 'package:e_commerce/common/layout/page_padding.dart';
import 'package:e_commerce/common/images/sized_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:e_commerce/common/layout/grid_layout.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/primary_header_container.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_image.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/common/widgets/shimmer/vertical_product_shimmer.dart';
import 'package:e_commerce/features/shop/controllers/banner_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/screens/all_products/all_products.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/home_appbar.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/latest_products.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/news_ticker.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProductController());
    final banners = Get.put(BannerController());

    return Scaffold(
      // backgroundColor: Colors.white,
      body: CustomScrollView(
          slivers: [
            // [HEADER]
            SliverToBoxAdapter(child: UPrimaryHeaderContainer(
              child: Column(
                children: [
                  // [APP BAR]
                  HomeAppbar(),

                  // [LATEST PRODUCTS]
                  // Same height as the profile card, so both headers match
                  PagePadding(maxWidth: USizes.pageWidth, child: Container(
                    height: USizes.headerContentHeight,
                    padding: const EdgeInsets.symmetric(horizontal: USizes.defaultSpace),
                    alignment: Alignment.centerLeft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nuevos Productos',
                          style: Theme.of(context).textTheme.labelLarge!.copyWith(
                            color: UColors.white,
                            height: 1.2,
                          ),
                        ),
                        const LatestProducts(),
                      ],
                    ),
                  )),
                  SizedBox(height: USizes.spaceBtwSections),
                ],
              ),
            )),

            // [BODY / banner and list of products]
            // Moved up over the empty 20px that the curved edge leaves below the header
            SliverToBoxAdapter(child: Transform.translate(offset: const Offset(0, -20), child: Column(
              children: [
                const SizedBox(height: 2.5),

                // [NEWS] Full width
                Obx(() => NewsTicker(news: banners.news.toList())),
                const SizedBox(height: 2.5),

                // [SLIDER]
                PagePadding(
                  maxWidth: USizes.pageWidth,
                  // On computers each banner has its own space at the sides
                  padding: EdgeInsets.symmetric(
                    horizontal: isWideScreen(context) ? USizes.defaultSpace - USizes.sm : USizes.defaultSpace,
                  ),
                  child: const PromoSlider(),
                ),

                // [POPULAR PRODUCTS]
                PagePadding(
                  maxWidth: USizes.pageWidth,
                  padding: const EdgeInsets.only(
                    top: 5,
                    left: USizes.defaultSpace,
                    right: USizes.defaultSpace,
                    bottom: USizes.defaultSpace - 20,
                  ),
                  child: Column(
                    children: [
                      // Heading
                      SectionHeading(
                        title: 'Productos Populares',
                        onPressed: () => Get.to(
                          () => AllProducts(
                            title: 'Productos Populares',
                            // query: FirebaseFirestore.instance.collection('Products').where('isFeatured', isEqualTo: true).limit(6),
                            futureMethod: controller.getAllProducts(),
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Popular Products
                      Obx(() {
                        if (controller.isLoading.value) {
                          return VerticalProductShimmer();
                        }
                        if (controller.featuredProducts.isEmpty) {
                          return Center(
                            child: Text(
                              'No hay productos',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          );
                        }

                        return GridLayout(
                          itemCount: controller.featuredProducts.length,
                          itemBuilder: (_, index) => ProductCardVertical(
                            product: controller.featuredProducts[index],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ))),
          ],
      ),
    );
  }
}

class PromoSlider extends StatelessWidget {
  const PromoSlider({super.key});

  Future<void> _load(BuildContext context, String url) => precacheImage(
    sizedImage(context, appImage(url), MediaQuery.sizeOf(context).width),
    context,
    onError: (_, _) {}, // The banner itself shows the error
  );

  /// After the last banner comes the first one again
  void _loadNext(BuildContext context, BannerController controller, int index) {
    final banners = controller.banners;
    if (banners.isNotEmpty) _load(context, banners[index % banners.length].imageUrl);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(BannerController());
    return Obx(() {
      if (controller.isLoading.value)
        return ShimmerEffect(width: double.infinity, height: 190);

      if (controller.banners.isEmpty) {
        return Center(child: Text('No hay productos'));
      } else {
        // On computers, one banner would fill the whole window: two are shown side by side
        final sideBySide = isWideScreen(context);
        final visible = sideBySide ? 2 : 1;

        // Only the next banner is downloaded, once the visible ones are ready.
        // All of them at the start would delay the photos of the products
        _load(context, controller.banners[0].imageUrl).then((_) {
          if (context.mounted) _loadNext(context, controller, visible);
        });

        return Column(
          children: [
            CarouselSlider(
              options: CarouselOptions(
                padEnds: sideBySide && controller.banners.length == 1, // A single one is centered
                aspectRatio: sideBySide ? 32 / 9 : 16 / 9,
                viewportFraction: sideBySide ? 0.5 : 1,
                autoPlay: controller.banners.length > 1,
                autoPlayInterval: const Duration(seconds: 5),
                onPageChanged: (index, _) {
                  controller.updatePageIndicator(index);
                  _loadNext(context, controller, index + visible);
                },
              ),
              items: controller.banners
                  .map(
                    (banner) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: sideBySide ? USizes.sm : 0),
                      child: RoundedImage(
                        fit: BoxFit.fill,
                        width: double.infinity,
                        imageUrl: banner.imageUrl,
                        onPressed: () => Get.toNamed(banner.targetScreen),
                      ),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 7.5),

            // Its own Obx, so changing the dots doesn't rebuild the moving carousel
            Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < controller.banners.length; i++)
                  UCircularContainer(
                    width: 20,
                    height: 5,
                    margin: EdgeInsets.symmetric(horizontal: 4),
                    backgroundColor: controller.carouselCurrentIndex.value == i
                        ? UColors.primary
                        : Colors.grey,
                  ),
              ],
            )),
          ],
        );
      }
    });
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    this.textColor,
    this.showActionButton = true,
    required this.title,
    this.buttonTitle = 'Ver todos',
    this.onPressed,
  });

  final Color? textColor;
  final bool showActionButton;
  final String title, buttonTitle;
  final void Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [

        Flexible(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium!.apply(color: textColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (showActionButton)
          Container( 
            // color:Colors.red, 
            child:  
              TextButton(
                style: TextButton.styleFrom(
                  overlayColor: Colors.transparent,
                  padding: EdgeInsets.symmetric(horizontal: 0.0, vertical: 0.0),
                  // Without the default width, the text lines up with the cards
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.standard,
                ),
                onPressed: onPressed, 
                child: 
                  Column(
                    children: [
                      Text(buttonTitle),
                    ],
                  )
            )
          ),
      ],
    );
  }
}
