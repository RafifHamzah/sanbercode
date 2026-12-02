import 'package:get/get.dart';

import '../../core/network/dio_client.dart';
import '../local/product_local_datasource.dart';
import '../remote/product_remote_datasource.dart';
import '../repository/product_repository.dart';

class ProductRepositoryBinding {
  const ProductRepositoryBinding._();

  static void ensureRegistered() {
    if (!Get.isRegistered<DioClient>()) {
      Get.put<DioClient>(DioClient(), permanent: true);
    }
    if (!Get.isRegistered<ProductRemoteDataSource>()) {
      Get.put<ProductRemoteDataSource>(
        ProductRemoteDataSourceImpl(Get.find<DioClient>().dio),
        permanent: true,
      );
    }
    if (!Get.isRegistered<ProductRepository>()) {
      Get.put<ProductRepository>(
        ProductRepositoryImpl(
          Get.find<ProductRemoteDataSource>(),
          Get.isRegistered<ProductLocalDataSource>()
              ? Get.find<ProductLocalDataSource>()
              : null,
        ),
        permanent: true,
      );
    }
  }
}
