import 'package:get/get.dart';

import '../../../data/models/product_model.dart';
import '../../../data/repository/product_repository.dart';
import '../../cart/controllers/cart_controller.dart';

class WishlistController extends GetxController {
  WishlistController({
    required this.productRepository,
    required this.cartController,
  });

  final ProductRepository productRepository;
  final CartController cartController;

  List<ProductModel> get favorites =>
      cartController.favoriteProducts.values.toList(growable: false);

  Future<void> removeFavorite(ProductModel product) async {
    await productRepository.toggleWishlist(product);
    cartController.favoriteProducts.remove(product.id);
  }

  Future<void> clearWishlist() async {
    await productRepository.clearWishlist();
    cartController.favoriteProducts.clear();
  }

  void addToCart(ProductModel product) {
    cartController.addItem(product, size: 42);
  }
}
