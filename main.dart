import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'interceptors/auth_interceptor.dart';
import 'screens/countries_list.dart';

const String apiKey = 'WBMagxBv0Nq24C6up7ZiX4jQj8TpMbnAsmmeH5rJ';
final service = GetIt.instance;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupService();
  runApp(const MyApp());
}

void setupService() {
  service.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.api-ninjas.com/v1/',
      ),
    );

    dio.interceptors.add(AuthInterceptor(apiKey));
    dio.interceptors.add(PrettyDioLogger(compact: true));

    return dio;
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Справочник стран',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const CountriesList(),
    );
  }
}