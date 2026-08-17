import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../models/current_weather_model.dart';
import '../models/forecast_model.dart';
import '../services/weather_service.dart';
import '../main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final WeatherService _weatherService = WeatherService();
  final TextEditingController _searchController = TextEditingController();
  CurrentWeather? _currentWeather;
  List<ForecastItem>? _forecast;
  bool _isLoading = true;
  String? _errorMessage;
  String _currentCity = "Islamabad";

  // Location persistence tracking
  double? _currentLat;
  double? _currentLon;
  bool _isGpsMode = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final cachedData = await _weatherService.getCachedData();
    if (cachedData != null) {
      setState(() {
        _currentWeather = cachedData['current'];
        _forecast = cachedData['forecast'];
        _currentCity = _currentWeather!.cityName;
        _isLoading = false;
      });
      // Silent update in background
      _refreshCurrentData(isSilent: true);
    } else {
      _fetchWeatherData(_currentCity);
    }
  }

  // Unified Refresh Function
  Future<void> _refreshCurrentData({bool isSilent = false}) async {
    if (_isGpsMode && _currentLat != null && _currentLon != null) {
      await _fetchWeatherByCoords(_currentLat!, _currentLon!, isSilent: isSilent);
    } else {
      await _fetchWeatherData(_currentCity, isSilent: isSilent);
    }
  }

  Future<void> _fetchWeatherData(String cityName, {bool isSilent = false}) async {
    if (!mounted) return;
    if (!isSilent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final weather = await _weatherService.getCurrentWeatherByCity(cityName);
      final forecast = await _weatherService.getForecastByCity(cityName);

      await _weatherService.cacheWeatherData(weather, forecast);

      if (!mounted) return;
      setState(() {
        _currentWeather = weather;
        _forecast = forecast;
        _currentCity = cityName;
        _isGpsMode = false; // Reset to city mode
        _isLoading = false;
        _searchController.clear();
      });
    } catch (e) {
      if (isSilent) return;
      _handleError(e);
    }
  }

  Future<void> _fetchWeatherByCoords(double lat, double lon, {bool isSilent = false}) async {
    if (!mounted) return;
    if (!isSilent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final weather = await _weatherService.getCurrentWeatherByCoords(lat, lon);
      final forecast = await _weatherService.getForecastByCoords(lat, lon);

      await _weatherService.cacheWeatherData(weather, forecast);

      if (!mounted) return;
      setState(() {
        _currentWeather = weather;
        _forecast = forecast;
        _currentCity = weather.cityName;
        _currentLat = lat;
        _currentLon = lon;
        _isGpsMode = true; // Lock into GPS mode
        _isLoading = false;
      });
    } catch (e) {
      if (isSilent) return;
      _handleError(e);
    }
  }

  Future<void> _fetchWeatherByLocation() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Location services are disabled.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Location permissions are denied';
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied. Please enable them in settings.';
      }

      final position = await Geolocator.getCurrentPosition();
      await _fetchWeatherByCoords(position.latitude, position.longitude);
    } catch (e) {
      _handleError(e);
    }
  }

  void _handleError(Object e) {
    if (!mounted) return;
    String message = e.toString();
    if (message.contains('SocketException') || message.contains('HttpException')) {
      message = "No internet connection. Please check your network and try again.";
    }

    setState(() {
      _errorMessage = message;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (value) {
                        if (value.isNotEmpty) _fetchWeatherData(value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search city...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.arrow_forward),
                          onPressed: () {
                            if (_searchController.text.isNotEmpty) {
                              _fetchWeatherData(_searchController.text);
                            }
                          },
                        ),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _fetchWeatherByLocation,
                    icon: const Icon(Icons.my_location),
                    tooltip: "Current Location",
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? _buildLoadingSkeleton(theme, isDark)
                  : _errorMessage != null
                  ? _buildErrorState(theme)
                  : RefreshIndicator(
                onRefresh: () => _refreshCurrentData(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Welcome 👋', style: theme.textTheme.bodyLarge),
                              Text(
                                _currentWeather?.cityName ?? 'User',
                                style: theme.textTheme.displayLarge?.copyWith(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: Icon(
                              isDark ? Icons.wb_sunny : Icons.nightlight_round,
                              color: isDark ? Colors.orangeAccent : Colors.blueGrey,
                              size: 28,
                            ),
                            onPressed: () {
                              MorningWeatherApp.of(context)?.toggleTheme();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _buildMainWeatherCard(isDark, theme),
                      const SizedBox(height: 32),
                      Text(
                        'Hourly Forecast',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _forecast?.length ?? 0,
                          itemBuilder: (context, index) {
                            final item = _forecast![index];

                            String time;
                            if (index == 0) {
                              time = "Now";
                            } else {
                              time = DateFormat('E HH:mm').format(item.dateTime);
                            }

                            return _buildHourlyItem(
                              context,
                              time,
                              item.iconCode,
                              '${item.temperature.round()}°C',
                              index == 0,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        '5-Day Forecast',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      ...(_forecast != null
                          ? _weatherService.groupForecastByDay(_forecast!).map((item) {
                        return _buildDailyForecast(
                          context,
                          DateFormat('EEE').format(item.dateTime),
                          '${item.temperature.round()}°C',
                          item.iconCode,
                          item.condition,
                        );
                      }).toList()
                          : []),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainWeatherCard(bool isDark, ThemeData theme) {
    if (_currentWeather == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF3E52E8), const Color(0xFF2D358C)]
              : [const Color(0xFF4A90E2), const Color(0xFF87CEFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_currentWeather!.temperature.round()}°',
                    style: const TextStyle(
                      fontSize: 72,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    _currentWeather!.condition,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Image.network(
                'https://openweathermap.org/img/wn/${_currentWeather!.iconCode}@4x.png',
                width: 100,
                height: 100,
                errorBuilder: (_, __, ___) => const Icon(Icons.wb_cloudy_rounded, size: 80, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'High: ${_currentWeather!.tempMax.round()}°C',
                style: TextStyle(color: Colors.white.withOpacity(0.9)),
              ),
              const SizedBox(width: 16),
              Text(
                'Low: ${_currentWeather!.tempMin.round()}°C',
                style: TextStyle(color: Colors.white.withOpacity(0.9)),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: Divider(color: Colors.white24),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildWeatherDetail('Humidity', '${_currentWeather!.humidity}%'),
              _buildWeatherDetail('Wind', '${_currentWeather!.windSpeed.round()} Km/h'),
              _buildWeatherDetail('Feels Like', '${_currentWeather!.feelsLike.round()}°C'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherDetail(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _buildHourlyItem(BuildContext context, String time, String iconCode, String temp, bool isSelected) {
    final theme = Theme.of(context);
    return Container(
      width: 90,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? Colors.transparent : theme.dividerColor.withOpacity(0.1),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            time,
            style: TextStyle(
              color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 4),
          Image.network(
            'https://openweathermap.org/img/wn/$iconCode.png',
            width: 40,
            height: 40,
            errorBuilder: (_, __, ___) => Icon(
              Icons.wb_cloudy_outlined,
              color: isSelected ? Colors.white : theme.colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            temp,
            style: TextStyle(
              color: isSelected ? Colors.white : theme.textTheme.bodyLarge?.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyForecast(BuildContext context, String day, String temp, String iconCode, String condition) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              day,
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            temp,
            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          Image.network(
            'https://openweathermap.org/img/wn/$iconCode.png',
            width: 30,
            height: 30,
            errorBuilder: (_, __, ___) => Icon(Icons.wb_sunny_outlined, color: theme.colorScheme.primary, size: 22),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              condition,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 80, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _refreshCurrentData(),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton(ThemeData theme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(width: 150, height: 20, color: Colors.grey.withOpacity(0.2)),
              Container(width: 30, height: 30, color: Colors.grey.withOpacity(0.2)),
            ],
          ),
          const SizedBox(height: 8),
          Container(width: 100, height: 24, color: Colors.grey.withOpacity(0.2)),
          const SizedBox(height: 24),
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          const SizedBox(height: 32),
          Container(width: 120, height: 24, color: Colors.grey.withOpacity(0.2)),
          const SizedBox(height: 16),
          Row(
            children: List.generate(4, (index) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Container(width: 70, height: 100, decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(20))),
            )),
          ),
        ],
      ),
    );
  }
}