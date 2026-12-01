import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/order_model.dart';

class OrdersController extends GetxController {
  static const filterTabs = ['Semua', 'Diproses', 'Dikirim', 'Selesai'];

  final FirebaseFirestore db = FirebaseFirestore.instance;

  final orders = <OrderModel>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final selectedTab = 0.obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSubscription;

  /// Daftar pesanan yang sudah difilter sesuai tab status yang dipilih.
  List<OrderModel> get filteredOrders {
    final tab = filterTabs[selectedTab.value];
    if (tab == 'Semua') return orders;
    return orders.where((order) => order.status == tab).toList();
  }

  @override
  void onInit() {
    super.onInit();
    initOrderStream();
  }

  void changeTab(int index) => selectedTab.value = index;

  void initOrderStream() {
    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid ?? 'guest-user';

    isLoading.value = true;
    errorMessage.value = null;
    _ordersSubscription?.cancel();

    // Sesi 10: Rantai Alur Mendengarkan Data Real-Time Cloud Firestore
    _ordersSubscription = db
        // 1. collection('orders'): menunjuk ke koleksi tempat semua nota transaksi disimpan.
        .collection('orders')
        // 2. where('userId', ...): hanya menerima transaksi milik akun yang sedang login.
        .where('userId', isEqualTo: currentUserId)
        // 3. snapshots(): membuka aliran data (Stream) real-time dari cloud.
        .snapshots()
        // 4. listen(...): callback yang bereaksi setiap kali snapshot baru tiba.
        .listen(
          (snapshot) {
            // 5. Mengubah setiap dokumen mentah menjadi objek OrderModel (type-safe).
            final fetched = snapshot.docs
                .map((doc) => OrderModel.fromMap(doc.data(), doc.id))
                .toList();

            // 6. Urutkan pesanan terbaru di paling atas secara lokal
            //    (menghindari error composite index di server).
            fetched.sort((a, b) => b.createdAt.compareTo(a.createdAt));

            // 7. Update list reaktif GetX agar OrdersView (Obx) me-render ulang.
            orders.assignAll(fetched);
            isLoading.value = false;
          },
          onError: (Object error) {
            isLoading.value = false;
            errorMessage.value =
                error is FirebaseException && error.code == 'permission-denied'
                ? 'Akses Firestore ditolak. Periksa Security Rules di Firebase Console.'
                : 'Gagal memuat riwayat pesanan. Periksa koneksi internet Anda.';
          },
        );
  }

  void trackOrder(OrderModel order) {
    Get.snackbar(
      'Lacak Pesanan',
      'Pesanan ${order.id} via ${order.courier} berstatus ${order.status}.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.primary,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }

  @override
  void onClose() {
    // SANGAT PENTING: Membatalkan langganan stream saat controller dihancurkan
    // agar tidak terjadi memory leak / zombie listener.
    _ordersSubscription?.cancel();
    super.onClose();
  }
}
