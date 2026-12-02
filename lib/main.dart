import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/core/services/auth_service.dart';
import 'app/core/theme/app_theme.dart';
import 'app/data/local/cart_local_datasource.dart';
import 'app/data/local/product_local_datasource.dart';
import 'app/data/local/storage_service.dart';
import 'app/routes/app_pages.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Sesi 06: Pastikan engine Flutter terinisialisasi
  WidgetsFlutterBinding.ensureInitialized();

  // Sesi 10: Inisialisasi locale formatting untuk penanggalan bahasa Indonesia (id_ID)
  await initializeDateFormatting('id_ID', null);

  // Sesi 09: Inisialisasi Firebase Core
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final preferences = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(preferences, permanent: true);

  final storageService = await Get.putAsync<StorageService>(
    () => StorageService().init(),
    permanent: true,
  );

  await Get.putAsync<AuthService>(
    () => AuthService().init(prefs: preferences),
    permanent: true,
  );

  await Get.putAsync<ProductLocalDataSource>(() async {
    final localDataSource = ProductLocalDataSourceImpl();
    await localDataSource.init();
    return localDataSource;
  }, permanent: true);

  await Get.putAsync<CartLocalDataSource>(() async {
    final localDataSource = CartLocalDataSourceImpl();
    await localDataSource.init();
    return localDataSource;
  }, permanent: true);

  runApp(
    GetMaterialApp(
      title: "KicksStore",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: storageService.themeMode,
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
    ),
  );
}
