import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models/cart_item_model.dart';

abstract interface class CartLocalDataSource {
  Future<void> init();
  List<CartItemModel> getItems();
  Future<void> saveItems(List<CartItemModel> items);
  Future<void> clear();
}

class CartLocalDataSourceImpl implements CartLocalDataSource {
  static const boxName = 'cart_box';

  late Box<CartItemModel> _box;

  @override
  Future<void> init() async {
    await Hive.initFlutter();
    _box = Hive.isBoxOpen(boxName)
        ? Hive.box<CartItemModel>(boxName)
        : await Hive.openBox<CartItemModel>(boxName);
  }

  @override
  List<CartItemModel> getItems() => _box.values.toList(growable: false);

  @override
  Future<void> saveItems(List<CartItemModel> items) async {
    await _box.clear();
    for (final item in items) {
      await _box.put(item.id, item);
    }
  }

  @override
  Future<void> clear() => _box.clear();
}
