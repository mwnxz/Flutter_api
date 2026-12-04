import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../services/countries_service.dart';

class CountriesList extends StatefulWidget {
  const CountriesList({super.key});

  @override
  State<CountriesList> createState() => _CountriesListState();
}

class _CountriesListState extends State<CountriesList> {
  final _searchController = TextEditingController();

  List<Country> _savedCountries = [];

  bool _isLoading = false;
  bool _sortByPopulation = false;

  Future<void> _searchInApi() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) return;

    final alreadyExists = _savedCountries.any(
      (country) => country.name.toLowerCase() == query.toLowerCase(),
    );

    if (alreadyExists) {
      _showMessage('Эта страна уже есть в списке');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await CountriesService().fetchCountries(query);

      if (!mounted) return;

      setState(() {
        if (result.isNotEmpty) {
          _savedCountries.addAll(result);
          _savedCountries.sort((a, b) => a.name.compareTo(b.name));
          _showMessage('Найдено: ${result.first.name}');
        } else {
          _showMessage('Страна не найдена');
        }

        _isLoading = false;
        _searchController.clear();
      });
    } on DioException catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Ошибка сети: ${error.message}');
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Ошибка: $error');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  List<Country> get _visibleCountries {
    final search = _searchController.text.toLowerCase();

    final list = _savedCountries
        .where((country) => country.name.toLowerCase().contains(search))
        .toList();

    if (_sortByPopulation) {
      list.sort((a, b) => b.population.compareTo(a.population));
    } else {
      list.sort((a, b) => a.name.compareTo(b.name));
    }

    return list;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final countries = _visibleCountries;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Поиск стран'),
        actions: [
          IconButton(
            icon: Icon(
              _sortByPopulation ? Icons.sort_by_alpha : Icons.people,
            ),
            onPressed: () {
              setState(() {
                _sortByPopulation = !_sortByPopulation;
              });
            },
            tooltip: 'Сортировка',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      labelText: 'Введите страну (на английском)',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _searchInApi(),
                    onChanged: (_) {
                      setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _searchInApi,
                  child: const Text('Найти'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : countries.isEmpty
                    ? const Center(
                        child: Text(
                          'Список пуст.\nВведите страну, например France, и нажмите «Найти».',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        itemCount: countries.length,
                        itemBuilder: (context, index) {
                          final country = countries[index];

                          return ListTile(
                            leading: const Icon(Icons.flag),
                            title: Text(country.name),
                            subtitle: Text(
                              'Столица: ${country.capital} | '
                              'Население: ${country.population}',
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}