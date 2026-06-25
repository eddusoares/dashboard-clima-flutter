import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weather.dart';
import '../services/weather_service.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final WeatherService _service = WeatherService();
  final _searchController = TextEditingController();
  final List<Weather> _weathers = [];
  bool _isCelsius = true;
  bool _isLoading = false;
  String? _error;

  final List<String> _defaultCities = ['São Paulo', 'Londres', 'Tóquio'];

  @override
  void initState() {
    super.initState();
    _loadDefaultCities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaultCities() async {
    setState(() => _isLoading = true);
    try {
      final results = await _service.getMultipleCities(_defaultCities);
      setState(() {
        _weathers.addAll(results);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _searchCity() async {
    final city = _searchController.text.trim();
    if (city.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final weather = await _service.getWeather(city);
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('cities') ?? [];
      if (!saved.contains(city)) {
        saved.add(city);
        await prefs.setStringList('cities', saved);
      }
      setState(() {
        _weathers.add(weather);
        _isLoading = false;
      });
      _searchController.clear();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  double _convertTemp(double celsius) {
    return _isCelsius ? celsius : celsius * 9 / 5 + 32;
  }

  String _formatTemp(double celsius) {
    final temp = _convertTemp(celsius);
    final unit = _isCelsius ? '°C' : '°F';
    return '${temp.toStringAsFixed(1)}$unit';
  }

  IconData _getWeatherIcon(String icon) {
    if (icon.contains('01')) return Icons.wb_sunny;
    if (icon.contains('02') || icon.contains('03') || icon.contains('04')) {
      return Icons.cloud;
    }
    if (icon.contains('09') || icon.contains('10')) return Icons.umbrella;
    if (icon.contains('11')) return Icons.thunderstorm;
    if (icon.contains('13')) return Icons.ac_unit;
    return Icons.wb_cloudy;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard de Clima'),
        actions: [
          Row(
            children: [
              const Text('°C'),
              Switch(
                value: !_isCelsius,
                onChanged: (value) => setState(() => _isCelsius = !value),
              ),
              const Text('°F'),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Buscar cidade...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _searchCity(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _searchCity,
                  child: const Text('Buscar'),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() => _weathers.clear());
                await _loadDefaultCities();
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _weathers.length,
                itemBuilder: (context, index) {
                  final weather = _weathers[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        _getWeatherIcon(weather.icon),
                        size: 40,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        weather.city,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(weather.description),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatTemp(weather.temperature),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Sensação: ${_formatTemp(weather.feelsLike)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
