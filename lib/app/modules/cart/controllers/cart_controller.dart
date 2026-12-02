import 'package:get/get.dart';

import '../../../data/local/cart_local_datasource.dart';
import '../../../data/local/product_local_datasource.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../data/models/product_model.dart';

class CartController extends GetxController {
  CartController({this.cartLocalDataSource, this.productLocalDataSource});

  final CartLocalDataSource? cartLocalDataSource;
  final ProductLocalDataSource? productLocalDataSource;

  static const taxRate = 0.11;
  static const shippingCost = 25000.0;

  final items = <CartItemModel>[].obs;
  final favoriteProducts = <String, ProductModel>{}.obs;

  // Sesi 11: State Selective Checkout (disimpan di controller, bukan di Hive)
  final selectedItemIds = <String>{}.obs;

  /// Total seluruh pasang sepatu di keranjang (untuk badge ikon keranjang).
  int get totalItemCount =>
      items.fold(0, (total, item) => total + item.quantity);

  /// Daftar item yang sedang dicentang untuk checkout.
  List<CartItemModel> get selectedItems =>
      items.where((item) => selectedItemIds.contains(item.id)).toList();

  /// Apakah seluruh item di keranjang sedang dicentang?
  bool get isAllSelected =>
      items.isNotEmpty && selectedItemIds.length == items.length;

  /// Total jumlah pasang sepatu yang dipilih untuk checkout.
  int get selectedItemCount =>
      selectedItems.fold(0, (total, item) => total + item.quantity);

  /// Subtotal belanja (hanya menghitung item yang dicentang).
  double get subtotal =>
      selectedItems.fold(0, (total, item) => total + item.totalPrice);

  double get tax => (subtotal * taxRate).roundToDouble();

  double get shipping => selectedItems.isEmpty ? 0 : shippingCost;

  double get total => subtotal + tax + shipping;

  @override
  void onInit() {
    super.onInit();
    if (cartLocalDataSource != null) {
      items.assignAll(cartLocalDataSource!.getItems());
      selectedItemIds.assignAll(items.map((item) => item.id));
    }
    if (productLocalDataSource != null) {
      favoriteProducts.assignAll({
        for (final product in productLocalDataSource!.getWishlist())
          product.id: product,
      });
    }
  }

  bool isFavorite(String productId) => favoriteProducts.containsKey(productId);

  void addItem(ProductModel product, {required int size, int quantity = 1}) {
    if (quantity <= 0) return;

    final itemId = '${product.id}-$size';
    final index = items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      items.add(
        CartItemModel(product: product, size: size, quantity: quantity),
      );
      selectedItemIds.add(itemId);
      cartLocalDataSource?.saveItems(items.toList());
      return;
    }

    final existingItem = items[index];
    items[index] = existingItem.copyWith(
      quantity: existingItem.quantity + quantity,
    );
    selectedItemIds.add(itemId);
    cartLocalDataSource?.saveItems(items.toList());
  }

  void updateQuantity(CartItemModel item, int quantity) {
    final index = items.indexWhere((cartItem) => cartItem.id == item.id);
    if (index == -1) return;
    if (quantity <= 0) {
      items.removeAt(index);
      selectedItemIds.remove(item.id);
      cartLocalDataSource?.saveItems(items.toList());
      return;
    }
    items[index] = items[index].copyWith(quantity: quantity);
    cartLocalDataSource?.saveItems(items.toList());
  }

  void removeItem(CartItemModel item) {
    items.removeWhere((cartItem) => cartItem.id == item.id);
    selectedItemIds.remove(item.id);
    cartLocalDataSource?.saveItems(items.toList());
  }

  // Toggle pilihan checkbox pada 1 item belanja
  void toggleSelectItem(String cartItemId) {
    if (selectedItemIds.contains(cartItemId)) {
      selectedItemIds.remove(cartItemId);
    } else {
      selectedItemIds.add(cartItemId);
    }
  }

  // Centang semua / batalkan centang semua item
  void toggleSelectAll(bool? selectAll) {
    if (selectAll == true) {
      selectedItemIds.assignAll(items.map((item) => item.id));
    } else {
      selectedItemIds.clear();
    }
  }

  // Hapus hanya item-item yang sedang dicentang setelah checkout sukses
  Future<void> removeSelectedItemsAsync() async {
    final idsToRemove = selectedItemIds.toSet();
    items.removeWhere((item) => idsToRemove.contains(item.id));
    selectedItemIds.clear();
    await cartLocalDataSource?.saveItems(items.toList());
  }

  void clearCart() {
    items.clear();
    selectedItemIds.clear();
    cartLocalDataSource?.clear();
  }

  void toggleFavorite(ProductModel product) {
    if (favoriteProducts.containsKey(product.id)) {
      favoriteProducts.remove(product.id);
      productLocalDataSource?.removeFromWishlist(product.id);
    } else {
      favoriteProducts[product.id] = product;
      productLocalDataSource?.addToWishlist(product);
    }
  }

  void removeFavorite(String productId) {
    favoriteProducts.remove(productId);
    productLocalDataSource?.removeFromWishlist(productId);
  }

  void clearFavorites() {
    favoriteProducts.clear();
    productLocalDataSource?.clearWishlist();
  }
}
