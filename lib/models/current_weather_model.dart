class CurrentWeather {
  final String cityName;
  final double temperature;
  final double feelsLike;
  final double tempMax;
  final double tempMin;
  final String condition;
  final String conditionDescription;
  final String iconCode;
  final int humidity;
  final double windSpeed;
  final DateTime dateTime;

  CurrentWeather({
    required this.cityName,
    required this.temperature,
    required this.feelsLike,
    required this.tempMax,
    required this.tempMin,
    required this.condition,
    required this.conditionDescription,
    required this.iconCode,
    required this.humidity,
    required this.windSpeed,
    required this.dateTime,
  });

  factory CurrentWeather.fromJson(Map<String, dynamic> json) {
    final weatherList = json['weather'] as List?;
    final weatherObj = (weatherList != null && weatherList.isNotEmpty)
        ? weatherList[0] as Map<String, dynamic>?
        : null;

    final mainObj = json['main'] as Map<String, dynamic>?;
    final windObj = json['wind'] as Map<String, dynamic>?;

    return CurrentWeather(
      cityName: json['name'] as String? ?? '',
      temperature: (mainObj?['temp'] as num?)?.toDouble() ?? 0.0,
      feelsLike: (mainObj?['feels_like'] as num?)?.toDouble() ?? 0.0,
      tempMax: (mainObj?['temp_max'] as num?)?.toDouble() ?? 0.0,
      tempMin: (mainObj?['temp_min'] as num?)?.toDouble() ?? 0.0,
      condition: weatherObj?['main'] as String? ?? '',
      conditionDescription: weatherObj?['description'] as String? ?? '',
      iconCode: weatherObj?['icon'] as String? ?? '',
      humidity: (mainObj?['humidity'] as num?)?.toInt() ?? 0,
      windSpeed: (windObj?['speed'] as num?)?.toDouble() ?? 0.0,
      dateTime: json['dt'] != null
          ? DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': cityName,
      'main': {
        'temp': temperature,
        'feels_like': feelsLike,
        'temp_max': tempMax,
        'temp_min': tempMin,
        'humidity': humidity,
      },
      'weather': [
        {
          'main': condition,
          'description': conditionDescription,
          'icon': iconCode,
        }
      ],
      'wind': {
        'speed': windSpeed,
      },
      'dt': dateTime.millisecondsSinceEpoch ~/ 1000,
    };
  }
}