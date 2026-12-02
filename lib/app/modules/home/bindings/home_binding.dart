import 'package:get/get.dart';

import '../../../data/bindings/product_repository_binding.dart';
import '../../cart/bindings/cart_binding.dart';
import '../../cart/controllers/cart_controller.dart';
import '../../../data/repository/product_repository.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    CartBinding.ensureRegistered();
    ProductRepositoryBinding.ensureRegistered();
    Get.lazyPut<HomeController>(
      () => HomeController(
        productRepository: Get.find<ProductRepository>(),
        cartController: Get.find<CartController>(),
      ),
    );
  }
}
