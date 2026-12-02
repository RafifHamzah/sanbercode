import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../data/models/order_model.dart';
import '../../../routes/app_pages.dart';
import '../../cart/controllers/cart_controller.dart';

class CourierOption {
  final String label;
  final String estimate;
  final int fee;

  const CourierOption({
    required this.label,
    required this.estimate,
    required this.fee,
  });
}

class CheckoutController extends GetxController {
  static const discountAmount = 25000.0;
  static const validCouponCodes = {'SMKBISA', 'KICKS10'};
  static bool isValidCouponCode(String code) =>
      validCouponCodes.contains(code.trim().toUpperCase());

  static const courierOptions = [
    CourierOption(label: 'JNE Regular', estimate: '2-3 hari', fee: 25000),
    CourierOption(label: 'J&T Express', estimate: '2-4 hari', fee: 22000),
    CourierOption(label: 'SiCepat BEST', estimate: '1-2 hari', fee: 35000),
  ];

  static const paymentMethods = [
    'COD (Bayar di Tempat)',
    'Transfer Bank (BCA / Mandiri)',
  ];

  final cartController = Get.find<CartController>();
  final couponController = TextEditingController();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final appliedCouponCode = RxnString();
  final selectedCourierIndex = 0.obs;
  final selectedPaymentIndex = 1.obs;
  final isSubmitting = false.obs;

  CourierOption get selectedCourier =>
      courierOptions[selectedCourierIndex.value];
  String get selectedCourierLabel => selectedCourier.label;
  String get selectedPaymentMethodLabel =>
      paymentMethods[selectedPaymentIndex.value];

  double get discount => appliedCouponCode.value == null ? 0 : discountAmount;

  /// Sesi 11: Hanya item yang dicentang di keranjang yang diproses checkout.
  List<CartItemModel> get itemsToCheckout => cartController.selectedItems;

  double get courierFee =>
      itemsToCheckout.isEmpty ? 0 : selectedCourier.fee.toDouble();

  double get total =>
      (cartController.subtotal + cartController.tax + courierFee - discount)
          .clamp(0, double.infinity);

  bool applyCoupon() {
    final code = couponController.text.trim().toUpperCase();
    if (!isValidCouponCode(code)) {
      appliedCouponCode.value = null;
      Get.snackbar(
        'Kupon Tidak Valid',
        'Kode kupon promo tidak ditemukan atau telah kedaluwarsa.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
      return false;
    }

    appliedCouponCode.value = code;
    Get.snackbar(
      'Kupon Berhasil Dipasang 🎉',
      'Diskon Rp 25.000 telah diterapkan untuk pesananmu.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
    );
    return true;
  }

  bool validateShippingForm() => formKey.currentState?.validate() ?? false;

  /// Sesi 10: Menyimpan transaksi pesanan ke koleksi `orders` di Cloud Firestore,
  /// mengosongkan keranjang, lalu memindahkan pengguna ke halaman Riwayat Pesanan.
  Future<void> placeOrder() async {
    if (isSubmitting.value) return;
    if (!validateShippingForm()) return;
    if (itemsToCheckout.isEmpty) {
      Get.snackbar(
        'Belum Ada Item Dipilih',
        'Centang minimal satu sepatu di keranjang sebelum membuat pesanan.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.warning,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    isSubmitting.value = true;
    try {
      // Simpan data transaksi pesanan ke Cloud Firestore
      final firestore = FirebaseFirestore.instance;
      final orderId = 'ORD-${DateTime.now().millisecondsSinceEpoch}';
      final currentUser = FirebaseAuth.instance.currentUser;

      final order = OrderModel(
        id: orderId,
        userId: currentUser?.uid ?? 'guest-user',
        userEmail: currentUser?.email ?? 'guest@kicksstore.com',
        recipientName: nameController.text.trim(),
        recipientPhone: phoneController.text.trim(),
        shippingAddress: addressController.text.trim(),
        courier: selectedCourierLabel,
        paymentMethod: selectedPaymentMethodLabel,
        // Mengambil HANYA item keranjang yang dicentang (Selective Checkout)
        items: itemsToCheckout
            .map(
              (cartItem) => OrderItemModel(
                productId: cartItem.product.id,
                name: cartItem.product.name,
                image: cartItem.product.image,
                size: cartItem.size,
                price: cartItem.product.price,
                quantity: cartItem.quantity,
              ),
            )
            .toList(),
        subtotal: cartController.subtotal.round(),
        tax: cartController.tax.round(),
        discount: discount.round(),
        courierFee: courierFee.round(),
        grandTotal: total.round(),
        status: 'Selesai',
        createdAt: DateTime.now(),
      );

      // Tulis dokumen ke root collection 'orders' dengan ID unik
      await firestore.collection('orders').doc(orderId).set(order.toMap());

      // Kosongkan HANYA item yang di-checkout; item yang tidak dicentang
      // tetap aman tersimpan di keranjang belanja (Hive).
      await cartController.removeSelectedItemsAsync();

      // Tampilkan notifikasi sukses dan pindahkan halaman secara otomatis
      Get.offAllNamed(Routes.ORDERS);
      Get.snackbar(
        'Berhasil 🎉',
        'Pesanan Berhasil Disimpan ke Cloud!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
    } on FirebaseException catch (error) {
      Get.snackbar(
        'Gagal Menyimpan Pesanan',
        error.code == 'permission-denied'
            ? 'Akses Firestore ditolak. Periksa Security Rules di Firebase Console.'
            : (error.message ?? 'Terjadi kesalahan saat menyimpan pesanan.'),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    } catch (_) {
      Get.snackbar(
        'Gagal Menyimpan Pesanan',
        'Periksa koneksi internet Anda lalu coba lagi.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    couponController.dispose();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.onClose();
  }
}
