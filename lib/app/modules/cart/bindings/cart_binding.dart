import 'package:get/get.dart';

import '../../../data/local/cart_local_datasource.dart';
import '../../../data/local/product_local_datasource.dart';
import '../controllers/cart_controller.dart';

class CartBinding extends Bindings {
  static void ensureRegistered() {
    if (!Get.isRegistered<CartController>()) {
      final cartLocalDataSource = Get.isRegistered<CartLocalDataSource>()
          ? Get.find<CartLocalDataSource>()
          : null;
      final productLocalDataSource = Get.isRegistered<ProductLocalDataSource>()
          ? Get.find<ProductLocalDataSource>()
          : null;
      Get.put<CartController>(
        CartController(
          cartLocalDataSource: cartLocalDataSource,
          productLocalDataSource: productLocalDataSource,
        ),
        permanent: true,
      );
    }
  }

  @override
  void dependencies() {
    ensureRegistered();
  }
}
