import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

final service = GetIt.instance;

class Country {
  final String name;
  final String capital;
  final int population;

  Country({
    required this.name,
    required this.capital,
    required this.population,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      name: json['name']?.toString() ?? 'Неизвестно',
      capital: json['capital']?.toString() ?? 'Нет данных',
      population: int.tryParse(json['population'].toString()) ?? 0,
    );
  }
}

class CountriesService {
  Future<List<Country>> fetchCountries(String query) async {
    final dio = service<Dio>();
    final response = await dio.get(
      'country',
      queryParameters: {'name': query},
    );

    final List<dynamic> data = response.data as List<dynamic>;

    return data.map((item) {
      return Country.fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }
}