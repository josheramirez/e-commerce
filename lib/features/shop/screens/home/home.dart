import 'package:carousel_slider/carousel_slider.dart';
import 'package:e_commerce/common/layout/grid_layout.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/primary_header_container.dart';
import 'package:e_commerce/common/widgets/commmo_shapes/containers/rounded_image.dart';
import 'package:e_commerce/common/widgets/products/product_cards/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/shimmer/shimmer_effect.dart';
import 'package:e_commerce/common/widgets/shimmer/vertical_product_shimmer.dart';
import 'package:e_commerce/dummy_data.dart';
import 'package:e_commerce/features/shop/controllers/banner_controller.dart';
import 'package:e_commerce/features/shop/controllers/product/product_controller.dart';
import 'package:e_commerce/features/shop/screens/all_products/all_products.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/home_appbar.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/latest_products.dart';
import 'package:e_commerce/features/shop/screens/home/widgets/news_ticker.dart';
import 'package:e_commerce/global_config.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/images.dart';
import 'package:e_commerce/utils/constants/sizes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ProductController());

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
                  Container(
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
                  ),
                  SizedBox(height: USizes.spaceBtwSections),
                ],
              ),
            )),

            // [BODY / banner and list of products]
            // Moved up over the empty 20px that the curved edge leaves below the header
            SliverToBoxAdapter(child: Transform.translate(offset: const Offset(0, -20), child: Padding(
                  padding: const EdgeInsets.only(
                    top: 5,
                    left: USizes.defaultSpace,
                    right: USizes.defaultSpace,
                    bottom: USizes.defaultSpace - 20,
                  ),
                  child: Column(
                    children: [
                      // [NEWS]
                      const NewsTicker(news: DummyData.news),
                      const SizedBox(height: 5),

                      // [SLIDER]
                      PromoSlider(),
                      SizedBox(height: USizes.sm),

                      // Heading
                      SectionHeading(
                        title: 'Productos Populares',
                        onPressed: () => Get.to(
                          () => AllProducts(
                            title: 'Productos Populares',
                            // query: FirebaseFirestore.instance.collection('Products').where('isFeatured', isEqualTo: true).limit(6),
                            futureMethod: controller.fetchAllFeaturedProducts(),
                          ),
                        ),
                      ),

                      // Popular Products
                      Obx(() {
                        if (controller.isLoading.value) {
                          return VerticalProductShimmer();
                        }
                        if (controller.featuredProducts.isEmpty) {
                          return Center(
                            child: Text(
                              'No Data Found',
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
            ))),
          ],
      ),
    );
  }
}

class PromoSlider extends StatelessWidget {
  const PromoSlider({super.key});

  // Width / height of the banner images, so they are not deformed
  static const double bannerRatio = 1.615;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(BannerController());
    return Obx(() {
      if (controller.isLoading.value)
        return ShimmerEffect(width: double.infinity, height: 190);

      if (controller.banners.isEmpty) {
        return Center(child: Text('No Data Found'));
      } else {
        return Column(
          children: [
            CarouselSlider(
              options: CarouselOptions(
                padEnds: false,
                viewportFraction: 1,
                aspectRatio: bannerRatio,
                autoPlay: controller.banners.length > 1,
                autoPlayInterval: const Duration(seconds: 5),
                onPageChanged: (index, _) =>
                    controller.updatePageIndicator(index),
              ),
              items: controller.banners
                  .map(
                    (banner) => RoundedImage(
                      fit: BoxFit.cover,
                      width: double.infinity,
                      imageUrl: banner.imageUrl,
                      isNetworkImage: GlobalConfig.instance.isNetworkImage,
                      onPressed: () => Get.toNamed(banner.targetScreen),
                    ),
                  )
                  .toList(),
            ),
            SizedBox(height: 12),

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

class VerticalImageText extends StatelessWidget {
  const VerticalImageText({
    super.key,
    required this.image,
    required this.title,
    this.textColor = UColors.white,
    this.backgroundColor = UColors.white,
    this.onTap,
  });

  final String image, title;
  final Color textColor;
  final Color? backgroundColor;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: USizes.spaceBtwItems),
        child: Column(
          children: [
            // Icon
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: UColors.white,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 0.0),
                  child: Image(
                    image: AssetImage(image.isEmpty ? Images.nullIcon : image),
                    fit: BoxFit.fill,
                    color: UColors.dark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: USizes.spaceBtwItems / 2),

            // Text
            SizedBox(
              width: 55,
              child: Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium!.apply(color: UColors.white),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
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

        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium!.apply(color: textColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
                  minimumSize: const Size(0, 40),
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
