import 'package:flutter/foundation.dart';

import '../../core/network/dio_exception.dart';
import '../../core/network/result.dart';
import '../local/product_local_datasource.dart';
import '../models/product_model.dart';
import '../remote/product_remote_datasource.dart';

abstract interface class ProductRepository {
  Future<Result<List<ProductModel>, String>> fetchProducts();
  List<ProductModel> getWishlist();
  Future<bool> toggleWishlist(ProductModel product);
  Future<void> clearWishlist();
}

class ProductRepositoryImpl implements ProductRepository {
  final ProductRemoteDataSource remoteDataSource;
  final ProductLocalDataSource? localDataSource;

  const ProductRepositoryImpl(this.remoteDataSource, [this.localDataSource]);

  ProductLocalDataSource get _localDataSource {
    final dataSource = localDataSource;
    if (dataSource == null) {
      throw StateError('ProductLocalDataSource belum diinisialisasi.');
    }
    return dataSource;
  }

  @override
  List<ProductModel> getWishlist() => _localDataSource.getWishlist();

  @override
  Future<bool> toggleWishlist(ProductModel product) async {
    final dataSource = _localDataSource;
    if (dataSource.getWishlist().any((item) => item.id == product.id)) {
      await dataSource.removeFromWishlist(product.id);
      return false;
    }
    await dataSource.addToWishlist(product);
    return true;
  }

  @override
  Future<void> clearWishlist() => _localDataSource.clearWishlist();

  @override
  Future<Result<List<ProductModel>, String>> fetchProducts() async {
    try {
      final products = await remoteDataSource.fetchProducts();
      await localDataSource?.cacheProducts(products);
      return Success<List<ProductModel>, String>(products);
    } on NetworkFailure catch (failure) {
      final cached =
          localDataSource?.getCachedProducts() ?? const <ProductModel>[];
      if (cached.isNotEmpty) {
        return Success<List<ProductModel>, String>(cached);
      }
      return Failure<List<ProductModel>, String>(failure.message);
    } on FormatException catch (exception) {
      return Failure<List<ProductModel>, String>(exception.message);
    } catch (error, stackTrace) {
      debugPrint('Unexpected error while fetching products: $error');
      debugPrintStack(stackTrace: stackTrace);
      return const Failure<List<ProductModel>, String>(
        'Terjadi kesalahan saat memuat katalog.',
      );
    }
  }
}
