import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/current_weather_model.dart';
import '../models/forecast_model.dart';

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);

  @override
  String toString() => message;
}

class WeatherService {
  static const String _apiKey = '525069cb1df07763a1b53ee80ebd4c3f';
  static const String _baseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String _cacheKeyCurrent = 'cached_current_weather';
  static const String _cacheKeyForecast = 'cached_forecast';

  Future<void> cacheWeatherData(CurrentWeather current, List<ForecastItem> forecast) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKeyCurrent, jsonEncode(current.toJson()));
    final forecastJson = forecast.map((e) => e.toJson()).toList();
    await prefs.setString(_cacheKeyForecast, jsonEncode(forecastJson));
  }

  Future<Map<String, dynamic>?> getCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentStr = prefs.getString(_cacheKeyCurrent);
    final forecastStr = prefs.getString(_cacheKeyForecast);

    if (currentStr != null && forecastStr != null) {
      final current = CurrentWeather.fromJson(jsonDecode(currentStr));
      final List forecastRaw = jsonDecode(forecastStr);
      final forecast = forecastRaw.map((e) => ForecastItem.fromJson(e)).toList();
      return {'current': current, 'forecast': forecast};
    }
    return null;
  }

  Future<CurrentWeather> getCurrentWeatherByCity(String cityName) async {
    final url = Uri.parse('$_baseUrl/weather?q=$cityName&units=metric&appid=$_apiKey');
    return _handleCurrentWeatherResponse(await http.get(url));
  }

  Future<CurrentWeather> getCurrentWeatherByCoords(double lat, double lon) async {
    final url = Uri.parse('$_baseUrl/weather?lat=$lat&lon=$lon&units=metric&appid=$_apiKey');
    return _handleCurrentWeatherResponse(await http.get(url));
  }

  Future<List<ForecastItem>> getForecastByCity(String cityName) async {
    final url = Uri.parse('$_baseUrl/forecast?q=$cityName&units=metric&appid=$_apiKey');
    return _handleForecastResponse(await http.get(url));
  }

  Future<List<ForecastItem>> getForecastByCoords(double lat, double lon) async {
    final url = Uri.parse('$_baseUrl/forecast?lat=$lat&lon=$lon&units=metric&appid=$_apiKey');
    return _handleForecastResponse(await http.get(url));
  }

  List<ForecastItem> groupForecastByDay(List<ForecastItem> items) {
    final Map<String, ForecastItem> dailyForecasts = {};

    for (var item in items) {
      final date = DateFormat('yyyy-MM-dd').format(item.dateTime);

      if (!dailyForecasts.containsKey(date)) {
        dailyForecasts[date] = item;
      } else {
        // Pick the one closest to 12:00 PM
        final currentDiff = (dailyForecasts[date]!.dateTime.hour - 12).abs();
        final newDiff = (item.dateTime.hour - 12).abs();

        if (newDiff < currentDiff) {
          dailyForecasts[date] = item;
        }
      }
    }

    return dailyForecasts.values.toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  CurrentWeather _handleCurrentWeatherResponse(http.Response response) {
    if (response.statusCode == 200) {
      return CurrentWeather.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 404) {
      throw WeatherException('City not found. Please check the spelling and try again.');
    } else {
      throw WeatherException('Failed to load weather data. Error: ${response.statusCode}');
    }
  }

  List<ForecastItem> _handleForecastResponse(http.Response response) {
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List list = data['list'];
      return list.map((item) => ForecastItem.fromJson(item)).toList();
    } else if (response.statusCode == 404) {
      throw WeatherException('City not found. Please check the spelling and try again.');
    } else {
      throw WeatherException('Failed to load forecast data. Error: ${response.statusCode}');
    }
  }
}
