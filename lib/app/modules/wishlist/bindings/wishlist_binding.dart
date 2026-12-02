import 'package:get/get.dart';

import '../../../data/bindings/product_repository_binding.dart';
import '../../../data/repository/product_repository.dart';
import '../../cart/bindings/cart_binding.dart';
import '../../cart/controllers/cart_controller.dart';
import '../controllers/wishlist_controller.dart';

class WishlistBinding extends Bindings {
  @override
  void dependencies() {
    CartBinding.ensureRegistered();
    ProductRepositoryBinding.ensureRegistered();
    Get.lazyPut<WishlistController>(
      () => WishlistController(
        productRepository: Get.find<ProductRepository>(),
        cartController: Get.find<CartController>(),
      ),
    );
  }
}
