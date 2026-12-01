import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../core/utils/currency_formatter.dart';

/// Snapshot detail satu produk yang dibeli di dalam sebuah pesanan.
/// Data produk disalin (bukan direferensikan) agar riwayat pesanan tetap
/// akurat walaupun harga/nama produk di katalog berubah di kemudian hari.
class OrderItemModel {
  final String productId;
  final String name;
  final String image;
  final int size;
  final int price;
  final int quantity;

  const OrderItemModel({
    required this.productId,
    required this.name,
    required this.image,
    required this.size,
    required this.price,
    required this.quantity,
  });

  int get subtotal => price * quantity;

  Map<String, dynamic> toMap() => {
    'productId': productId,
    'name': name,
    'image': image,
    'size': size,
    'price': price,
    'quantity': quantity,
    'subtotal': subtotal,
  };

  factory OrderItemModel.fromMap(Map<String, dynamic> map) => OrderItemModel(
    productId: map['productId']?.toString() ?? '',
    name: map['name']?.toString() ?? 'Produk KicksStore',
    image: map['image']?.toString() ?? '',
    size: (map['size'] as num?)?.toInt() ?? 0,
    price: (map['price'] as num?)?.toInt() ?? 0,
    quantity: (map['quantity'] as num?)?.toInt() ?? 1,
  );
}

/// Metadata lengkap satu invoice pesanan yang disimpan di koleksi `orders`.
class OrderModel {
  final String id;
  final String userId;
  final String userEmail;
  final String recipientName;
  final String recipientPhone;
  final String shippingAddress;
  final String courier;
  final String paymentMethod;
  final List<OrderItemModel> items;
  final int subtotal;
  final int tax;
  final int discount;
  final int courierFee;
  final int grandTotal;
  final String status;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.recipientName,
    required this.recipientPhone,
    required this.shippingAddress,
    required this.courier,
    required this.paymentMethod,
    required this.items,
    required this.subtotal,
    required this.tax,
    this.discount = 0,
    required this.courierFee,
    required this.grandTotal,
    this.status = 'Selesai',
    required this.createdAt,
  });

  int get totalQuantity =>
      items.fold(0, (total, item) => total + item.quantity);

  String get formattedGrandTotal => formatRupiah(grandTotal);

  /// Contoh hasil: "16 Nov 2026, 14:30".
  /// Dibungkus try-catch sebagai fallback jika locale id_ID belum diinisialisasi.
  String get formattedDate {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(createdAt);
    } catch (_) {
      return DateFormat('dd MMM yyyy, HH:mm').format(createdAt);
    }
  }

  // TUJUAN: Mengubah objek Dart menjadi Map<String, dynamic> siap kirim ke Firestore
  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'userEmail': userEmail,
    'recipientName': recipientName,
    'recipientPhone': recipientPhone,
    'shippingAddress': shippingAddress,
    'courier': courier,
    'paymentMethod': paymentMethod,
    'items': items.map((item) => item.toMap()).toList(),
    'subtotal': subtotal,
    'tax': tax,
    'discount': discount,
    'courierFee': courierFee,
    'grandTotal': grandTotal,
    'status': status,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  // TUJUAN: Membaca dokumen Firestore secara defensif terhadap Timestamp & format data
  factory OrderModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    final rawItems = map['items'] as List<dynamic>? ?? const [];
    return OrderModel(
      id: docId ?? map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      userEmail: map['userEmail']?.toString() ?? '',
      recipientName: map['recipientName']?.toString() ?? 'Pembeli KicksStore',
      recipientPhone: map['recipientPhone']?.toString() ?? '',
      shippingAddress: map['shippingAddress']?.toString() ?? '',
      courier: map['courier']?.toString() ?? 'Reguler',
      paymentMethod: map['paymentMethod']?.toString() ?? 'Transfer Bank',
      items: rawItems
          .whereType<Map>()
          .map(
            (item) => OrderItemModel.fromMap(Map<String, dynamic>.from(item)),
          )
          .toList(),
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
      tax: (map['tax'] as num?)?.toInt() ?? 0,
      discount: (map['discount'] as num?)?.toInt() ?? 0,
      courierFee: (map['courierFee'] as num?)?.toInt() ?? 0,
      grandTotal: (map['grandTotal'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'Selesai',
      createdAt: _parseDate(map['createdAt']),
    );
  }

  static DateTime _parseDate(Object? rawDate) {
    if (rawDate is Timestamp) return rawDate.toDate();
    if (rawDate is DateTime) return rawDate;
    if (rawDate is String) return DateTime.tryParse(rawDate) ?? DateTime.now();
    if (rawDate is int) return DateTime.fromMillisecondsSinceEpoch(rawDate);
    return DateTime.now();
  }
}
