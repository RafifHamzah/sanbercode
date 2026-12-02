import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/network/result.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repository/product_repository.dart';
import '../../cart/controllers/cart_controller.dart';

class HomeController extends GetxController {
  HomeController({
    required this.productRepository,
    required this.cartController,
  });

  final ProductRepository productRepository;
  final CartController cartController;

  final selectedCategory = 'Semua'.obs;
  final products = <ProductModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  final categories = const ['Semua', 'Mens Shoes'];

  // Sesi 11: State Pencarian & Pengurutan (Sorting)
  static const sortOptions = <String, String>{
    'default': 'Rekomendasi',
    'price_low': 'Harga: Terendah ke Tertinggi',
    'price_high': 'Harga: Tertinggi ke Terendah',
    'rating': 'Rating Tertinggi',
  };

  /// Teks yang sedang diketik (langsung berubah, dipakai untuk ikon X).
  final searchQuery = ''.obs;

  /// Kata kunci yang benar-benar dipakai untuk memfilter katalog.
  /// Hanya diperbarui oleh worker debounce setelah jeda 300ms.
  final appliedQuery = ''.obs;
  final sortBy = 'default'.obs;
  final searchController = TextEditingController();
  Worker? _searchWorker;

  bool get isFilterActive =>
      sortBy.value != 'default' || selectedCategory.value != 'Semua';

  /// Getter gabungan: filter kategori + kata kunci + pengurutan.
  List<ProductModel> get filteredProducts {
    // Duplikasi list agar sort() tidak merusak urutan data asli.
    var list = products.toList();

    // Filter 1: Kategori Produk
    final category = selectedCategory.value;
    if (category != 'Semua') {
      list = list
          .where((p) => p.category.toLowerCase() == category.toLowerCase())
          .toList();
    }

    // Filter 2: Kata Kunci Pencarian (Nama & Deskripsi)
    final query = appliedQuery.value.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list
          .where(
            (p) =>
                p.name.toLowerCase().contains(query) ||
                p.description.toLowerCase().contains(query),
          )
          .toList();
    }

    // Filter 3: Pengurutan (Sorting)
    switch (sortBy.value) {
      case 'price_low':
        list.sort((a, b) => a.price.compareTo(b.price));
      case 'price_high':
        list.sort((a, b) => b.price.compareTo(a.price));
      case 'rating':
        list.sort((a, b) => b.rating.compareTo(a.rating));
      default:
        break;
    }

    return list;
  }

  int get cartItemCount => cartController.totalItemCount;

  bool isFavorite(ProductModel product) =>
      cartController.isFavorite(product.id);

  @override
  void onInit() {
    super.onInit();
    // Worker GetX Debounce: menunggu jeda hening 300ms sebelum memfilter katalog
    _searchWorker = debounce<String>(
      searchQuery,
      (value) => appliedQuery.value = value,
      time: const Duration(milliseconds: 300),
    );
    syncFavorites();
    unawaited(fetchProducts(showFeedback: false));
  }

  void syncFavorites() {
    final favorites = productRepository.getWishlist();
    cartController.favoriteProducts.assignAll({
      for (final product in favorites) product.id: product,
    });
  }

  Future<void> fetchProducts({bool showFeedback = true}) async {
    if (isLoading.value) return;

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await productRepository.fetchProducts();
      switch (result) {
        case Success<List<ProductModel>, String>(data: final remoteProducts):
          products.assignAll(remoteProducts);
          if (showFeedback) {
            Get.snackbar(
              'Katalog Berhasil Diperbarui',
              'Berhasil mengunduh ${remoteProducts.length} sepatu terbaru dari server!',
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 2),
              backgroundColor: const Color(0xFF10B981),
              colorText: Colors.white,
              icon: const Icon(Icons.cloud_done_rounded, color: Colors.white),
              margin: const EdgeInsets.all(16),
              borderRadius: 12,
            );
          }
        case Failure<List<ProductModel>, String>(error: final error):
          if (products.isEmpty) {
            errorMessage.value = error;
          } else if (showFeedback) {
            Get.snackbar(
              'Mode Offline',
              'Koneksi ke server terputus. Menampilkan ${products.length} produk yang sudah dimuat.',
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 3),
              backgroundColor: const Color(0xFFEF4444),
              colorText: Colors.white,
              icon: const Icon(Icons.cloud_off_rounded, color: Colors.white),
              margin: const EdgeInsets.all(16),
              borderRadius: 12,
            );
          }
      }
    } finally {
      isLoading.value = false;
    }
  }

  void selectCategory(String category) {
    selectedCategory.value = category;
  }

  Future<void> toggleFavorite(ProductModel product) async {
    await productRepository.toggleWishlist(product);
    syncFavorites();
  }

  // Helper Method Interaksi UI
  void onSearchChanged(String value) => searchQuery.value = value;

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    appliedQuery.value = '';
  }

  void setSortBy(String sortOption) => sortBy.value = sortOption;

  void resetFilters() {
    clearSearch();
    selectedCategory.value = 'Semua';
    sortBy.value = 'default';
  }

  @override
  void onClose() {
    _searchWorker?.dispose();
    // Wajib: bersihkan memory controller input teks
    searchController.dispose();
    super.onClose();
  }
}
