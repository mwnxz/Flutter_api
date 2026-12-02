import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

const String apiKey = 'WBMagxBv0Nq24C6up7ZiX4jQj8TpMbnAsmmeH5rJ';
final service = GetIt.instance;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupService();
  runApp(const MyApp());
}

void setupService() {
  service.registerLazySingleton<Dio>(() {
    final dio = Dio(BaseOptions(
      baseUrl: 'https://api.api-ninjas.com/v1/',
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
    ));
    dio.interceptors.add(AuthInterceptor());
    dio.interceptors.add(PrettyDioLogger(
      requestHeader: false,
      requestBody: false,
      responseBody: false,
      compact: true,
    ));
    return dio;
  });
}

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-Api-Key'] = apiKey;
    debugPrint('REQUEST[${options.method}] => ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('RESPONSE[${response.statusCode}] => ${response.requestOptions.path}');
    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    debugPrint('ERROR[${error.response?.statusCode}] => ${error.message}');
    handler.next(error);
  }
}

class Country {
  Country({
    required this.name,
    required this.capital,
    required this.population,
  });

  final String name;
  final String capital;
  final int population;

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      name: json['name']?.toString() ?? 'Неизвестная страна',
      capital: json['capital']?.toString() ?? 'Нет данных',
      population: int.tryParse(json['population'].toString()) ?? 0,
    );
  }
}

class CountriesService {
  static const Map<String, List<String>> countriesByRegion = {
    'Европа': [
      'France', 'Germany', 'Italy', 'Spain', 'Greece',
      'Norway', 'Poland', 'Portugal', 'Sweden', 'Ukraine',
    ],
    'Азия': [
      'Japan', 'China', 'India', 'Thailand', 'Vietnam',
      'Indonesia', 'Malaysia', 'Nepal', 'Singapore', 'South Korea',
    ],
    'Африка': [
      'Egypt', 'Nigeria', 'Kenya', 'Morocco', 'Ghana',
      'Ethiopia', 'Tanzania', 'Uganda', 'Senegal', 'Tunisia',
    ],
  };

  Future<List<Country>> fetchCountries(String region) async {
    final dio = service<Dio>();
    final countries = <Country>[];
    final names = countriesByRegion[region] ?? [];

    for (final name in names) {
      final response = await dio.get('country', queryParameters: {'name': name});
      final data = response.data;
      if (data is List) {
        for (final item in data) {
          countries.add(Country.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    countries.sort((a, b) => a.name.compareTo(b.name));
    return countries;
  }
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF287D78)),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      ),
      home: const CountriesList(),
    );
  }
}

class CountriesList extends StatefulWidget {
  const CountriesList({super.key});

  @override
  State<CountriesList> createState() => _CountriesListState();
}

class _CountriesListState extends State<CountriesList> {
  final _searchController = TextEditingController();
  String _selectedRegion = 'Европа';
  List<Country> _countries = [];
  bool _isLoading = true;
  String? _error;
  bool _sortByPopulation = false;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _countries = [];
      _searchController.clear();
    });

    try {
      final countries = await CountriesService().fetchCountries(_selectedRegion);
      if (!mounted) return;
      setState(() => _countries = countries);
    } on DioException catch (error) {
      if (!mounted) return;
      final status = error.response?.statusCode;
      setState(() {
        if (status == 401 || status == 403) {
          _error = 'Ключ API неверный или у него нет доступа.';
        } else if (status == 429) {
          _error = 'Слишком много запросов. Попробуйте позже.';
        } else {
          _error = 'Не удалось загрузить данные. Проверьте подключение.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Не удалось обработать ответ сервера.');
    }

    if (mounted) setState(() => _isLoading = false);
  }

  List<Country> _getVisibleCountries() {
    final search = _searchController.text.toLowerCase();
    final countries = _countries
        .where((country) => country.name.toLowerCase().contains(search))
        .toList();

    if (_sortByPopulation) {
      countries.sort((a, b) => b.population.compareTo(a.population));
    } else {
      countries.sort((a, b) => a.name.compareTo(b.name));
    }
    return countries;
  }

  @override
  Widget build(BuildContext context) {
    final visibleCountries = _getVisibleCountries();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Справочник стран'),
        actions: [
          IconButton(
            tooltip: 'Изменить сортировку',
            onPressed: () => setState(() => _sortByPopulation = !_sortByPopulation),
            icon: Icon(_sortByPopulation ? Icons.sort_by_alpha : Icons.people_alt_outlined),
          ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: _loadCountries,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<String>(
                value: _selectedRegion,
                decoration: const InputDecoration(
                  labelText: 'Регион',
                  border: OutlineInputBorder(),
                ),
                items: CountriesService.countriesByRegion.keys.map((region) {
                  return DropdownMenuItem(value: region, child: Text(region));
                }).toList(),
                onChanged: (region) {
                  if (region == null) return;
                  setState(() => _selectedRegion = region);
                  _loadCountries();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Поиск по названию',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Row(
                children: [
                  Text(_selectedRegion),
                  const Spacer(),
                  Text('${visibleCountries.length} стран'),
                ],
              ),
            ),
            Expanded(child: _buildList(visibleCountries)),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<Country> countries) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadCountries, child: const Text('Повторить')),
          ],
        ),
      );
    }

    if (countries.isEmpty) {
      return const Center(child: Text('Страны не найдены'));
    }

    return ListView.builder(
      itemCount: countries.length,
      itemBuilder: (context, index) {
        final country = countries[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          child: ListTile(
            leading: const Icon(Icons.flag),
            title: Text(country.name),
            subtitle: Text(
              'Столица: ${country.capital}\nНаселение: ${country.population}',
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}
