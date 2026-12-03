import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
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
    ));
    dio.interceptors.add(AuthInterceptor());
    dio.interceptors.add(PrettyDioLogger(compact: true));
    return dio;
  });
}

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['X-Api-Key'] = apiKey;
    print('REQUEST[${options.method}] => ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print('RESPONSE[${response.statusCode}] => ${response.requestOptions.path}');
    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    print('ERROR[${error.message}]');
    handler.next(error);
  }
}

class Country {
  final String name;
  final String capital;
  final int population;

  Country({required this.name, required this.capital, required this.population});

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
    final response = await dio.get('country', queryParameters: {'name': query});
    
    final List<dynamic> data = response.data as List<dynamic>;
    return data.map((item) => Country.fromJson(item)).toList();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Справочник стран',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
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
  
  // Список стран, которые мы уже нашли и сохранили
  List<Country> _savedCountries = [];
  
  bool _isLoading = false;
  bool _sortByPopulation = false;

  // Метод запроса к API (вызывается по кнопке)
  Future<void> _searchInApi() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    // Проверяем, нет ли уже такой страны в списке
    bool alreadyExists = _savedCountries.any(
      (c) => c.name.toLowerCase() == query.toLowerCase()
    );
    if (alreadyExists) {
      _showMessage('Эта страна уже есть в списке');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await CountriesService().fetchCountries(query);
      
      setState(() {
        if (result.isNotEmpty) {
          _savedCountries.addAll(result);
          _savedCountries.sort((a, b) => a.name.compareTo(b.name));
          _showMessage('Найдено: ${result.first.name}');
        } else {
          _showMessage('Страна не найдена');
        }
        _isLoading = false;
        _searchController.clear(); // Очищаем поле после поиска
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage('Ошибка сети: $e');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  // Локальная фильтрация сохраненного списка (если пользователь начнет вводить текст, не нажимая "Найти")
  List<Country> get _visibleCountries {
    final search = _searchController.text.toLowerCase();
    final list = _savedCountries.where((c) => c.name.toLowerCase().contains(search)).toList();

    if (_sortByPopulation) {
      list.sort((a, b) => b.population.compareTo(a.population));
    } else {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Поиск стран'),
        actions: [
          IconButton(
            icon: Icon(_sortByPopulation ? Icons.sort_by_alpha : Icons.people),
            onPressed: () => setState(() => _sortByPopulation = !_sortByPopulation),
            tooltip: 'Сортировка',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Введите страну (на англ.)',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _searchInApi(), // Поиск по Enter
                    onChanged: (_) => setState(() {}), // Локальная фильтрация при вводе
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _searchInApi, // Поиск по кнопке
                  child: const Text('Найти'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _visibleCountries.isEmpty
                    ? const Center(
                        child: Text(
                          'Список пуст.\nВведите страну (например, France) и нажмите "Найти".',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: _visibleCountries.length,
                        itemBuilder: (context, index) {
                          final c = _visibleCountries[index];
                          return ListTile(
                            leading: const Icon(Icons.flag),
                            title: Text(c.name),
                            subtitle: Text('Столица: ${c.capital} | Население: ${c.population}'),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}