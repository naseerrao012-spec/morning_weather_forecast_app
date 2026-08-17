class ForecastItem {
  final DateTime dateTime;
  final double temperature;
  final String condition;
  final String iconCode;

  ForecastItem({
    required this.dateTime,
    required this.temperature,
    required this.condition,
    required this.iconCode,
  });

  factory ForecastItem.fromJson(Map<String, dynamic> json) {
    final weatherList = json['weather'] as List?;
    final weatherObj = (weatherList != null && weatherList.isNotEmpty)
        ? weatherList[0] as Map<String, dynamic>?
        : null;

    final mainObj = json['main'] as Map<String, dynamic>?;

    DateTime parsedDate;
    if (json['dt_txt'] != null) {
      parsedDate = DateTime.tryParse(json['dt_txt'] as String) ?? DateTime.now();
    } else if (json['dt'] != null) {
      parsedDate = DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000);
    } else {
      parsedDate = DateTime.now();
    }

    return ForecastItem(
      dateTime: parsedDate,
      temperature: (mainObj?['temp'] as num?)?.toDouble() ?? 0.0,
      condition: weatherObj?['main'] as String? ?? '',
      iconCode: weatherObj?['icon'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dt': dateTime.millisecondsSinceEpoch ~/ 1000,
      'main': {
        'temp': temperature,
      },
      'weather': [
        {
          'main': condition,
          'icon': iconCode,
        }
      ],
    };
  }
}