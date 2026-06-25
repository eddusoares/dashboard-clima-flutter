import 'dart:convert';

import 'package:dashboard_clima/models/weather.dart';
import 'package:http/http.dart' as http;

class WeatherService {
  static const String _apiKey = 'eb429cd12eac1bb6264841a3279a91fe';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';

  Future<Weather> getWeather(String city) async {
    final response = await http.get(
      Uri.parse(
        '$_baseUrl/weather?q=$city&appid=$_apiKey&units=metric&lang=pt_br',
      ),
    );

    if (response.statusCode == 200) {
      return Weather.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 404) {
      throw Exception('Cidade não encontrada');
    } else {
      throw Exception('Erro ao buscar clima: ${response.statusCode}');
    }
  }

  Future<List<Weather>> getMultipleCities(List<String> cities) async {
    final futures = cities.map((city) => getWeather(city)).toList();
    return Future.wait(futures);
  }
}
