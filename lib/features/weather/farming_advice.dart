import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/weather_provider.dart';
import 'package:share_plus/share_plus.dart';

class FarmingAdviceScreen extends StatefulWidget {
  const FarmingAdviceScreen({Key? key}) : super(key: key);

  @override
  State<FarmingAdviceScreen> createState() => _FarmingAdviceScreenState();
}

class _FarmingAdviceScreenState extends State<FarmingAdviceScreen> {
  final Map<String, bool> _expanded = {};

  @override
  Widget build(BuildContext context) {
    final weatherProvider = Provider.of<WeatherProvider>(context);
    final weather = weatherProvider.currentWeather;
    final condition = weather?.condition.toLowerCase() ?? 'unknown';
    final temp = weather?.temperature ?? 25;
    final humidity = weather?.humidity ?? 50;

    final adviceList = _generateAdvice(condition, temp, humidity);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farming Advice'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => weatherProvider.refreshWeather(),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              final adviceText = adviceList
                  .map((a) => '${a['title']}: ${a['advice']}')
                  .join('\n\n');
              Share.share('Farming Advice:\n\n$adviceText');
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFA5D6A7), Color(0xFF388E3C)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: weatherProvider.isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildWeatherHeader(weatherProvider),
              const SizedBox(height: 16),
              ...adviceList.map((advice) => _buildAdviceCard(advice)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherHeader(WeatherProvider provider) {
    final weather = provider.currentWeather;
    if (weather == null) {
      return const Text(
        'No weather data available',
        style: TextStyle(color: Colors.white, fontSize: 16),
      );
    }

    return Card(
      color: Colors.white.withOpacity(0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(
              provider.weatherIcon,
              style: const TextStyle(fontSize: 48),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weather.condition,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    weather.description,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${weather.temperature.toStringAsFixed(1)}°C | Humidity: ${weather.humidity.toInt()}%',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdviceCard(Map<String, dynamic> advice) {
    final title = advice['title'];
    final icon = advice['icon'] as IconData;
    final color = advice['color'] as Color;
    final priority = advice['priority'];
    final adviceText = advice['advice'];
    final expanded = _expanded[title] ?? false;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: Colors.white.withOpacity(0.95),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      child: ExpansionTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        subtitle: Row(
          children: [
            const Icon(Icons.flag, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              'Priority: $priority',
              style: TextStyle(
                color: priority == 'High'
                    ? Colors.red
                    : priority == 'Medium'
                    ? Colors.orange
                    : Colors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        initiallyExpanded: expanded,
        onExpansionChanged: (value) {
          setState(() {
            _expanded[title] = value;
          });
        },
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              adviceText,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
          ButtonBar(
            alignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  Share.share('$title:\n$adviceText');
                },
                icon: const Icon(Icons.share, color: Colors.green),
                label: const Text('Share', style: TextStyle(color: Colors.green)),
              ),
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Mark as Done'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _generateAdvice(String condition, double temp, double humidity) {
    final List<Map<String, dynamic>> advice = [];

    // Irrigation Advice
    if (condition.contains('rain')) {
      advice.add({
        'title': 'Irrigation Advice',
        'icon': Icons.water_drop,
        'color': Colors.blue,
        'priority': 'Low',
        'advice': 'Rain expected. Avoid irrigation today to prevent overwatering and soil erosion.',
      });
    } else if (humidity < 40) {
      advice.add({
        'title': 'Irrigation Advice',
        'icon': Icons.water_drop,
        'color': Colors.orange,
        'priority': 'High',
        'advice': 'Low humidity detected. Increase irrigation frequency to maintain soil moisture.',
      });
    } else {
      advice.add({
        'title': 'Irrigation Advice',
        'icon': Icons.water_drop,
        'color': Colors.green,
        'priority': 'Medium',
        'advice': 'Maintain regular irrigation schedule. Monitor soil moisture levels.',
      });
    }

    // Planting Recommendations
    if (temp > 30) {
      advice.add({
        'title': 'Planting Recommendations',
        'icon': Icons.grass,
        'color': Colors.redAccent,
        'priority': 'High',
        'advice': 'High temperature detected. Delay planting heat-sensitive crops like lettuce or spinach.',
      });
    } else if (temp < 15) {
      advice.add({
        'title': 'Planting Recommendations',
        'icon': Icons.grass,
        'color': Colors.orange,
        'priority': 'Medium',
        'advice': 'Cool weather. Ideal for planting cold-tolerant crops like peas, cabbage, or carrots.',
      });
    } else {
      advice.add({
        'title': 'Planting Recommendations',
        'icon': Icons.grass,
        'color': Colors.green,
        'priority': 'Low',
        'advice': 'Temperature is optimal for most crops. Proceed with planting as planned.',
      });
    }

    // Pest Control Advice
    if (humidity > 80) {
      advice.add({
        'title': 'Pest Control Advice',
        'icon': Icons.bug_report,
        'color': Colors.red,
        'priority': 'High',
        'advice': 'High humidity increases pest risk. Inspect crops for fungal infections and apply preventive sprays.',
      });
    } else if (temp > 32) {
      advice.add({
        'title': 'Pest Control Advice',
        'icon': Icons.bug_report,
        'color': Colors.orange,
        'priority': 'Medium',
        'advice': 'Hot weather may attract leafhoppers and mites. Use organic pest repellents if needed.',
      });
    } else {
      advice.add({
        'title': 'Pest Control Advice',
        'icon': Icons.bug_report,
        'color': Colors.green,
        'priority': 'Low',
        'advice': 'No major pest threats detected. Continue regular monitoring.',
      });
    }

    // Harvesting Recommendations
    if (condition.contains('storm') || condition.contains('rain')) {
      advice.add({
        'title': 'Harvesting Recommendations',
        'icon': Icons.agriculture,
        'color': Colors.red,
        'priority': 'High',
        'advice': 'Avoid harvesting during rain or storms. Wet crops can spoil quickly.',
      });
    } else if (condition.contains('clear') || condition.contains('sunny')) {
      advice.add({
        'title': 'Harvesting Recommendations',
        'icon': Icons.agriculture,
        'color': Colors.green,
        'priority': 'Low',
        'advice': 'Clear skies are ideal for harvesting. Ensure proper drying and storage.',
      });
    } else {
      advice.add({
        'title': 'Harvesting Recommendations',
        'icon': Icons.agriculture,
        'color': Colors.orange,
        'priority': 'Medium',
        'advice': 'Cloudy weather. Harvest if crops are mature but ensure proper ventilation during storage.',
      });
    }

    // Field Work Suggestions
    if (condition.contains('storm')) {
      advice.add({
        'title': 'Field Work Suggestions',
        'icon': Icons.construction,
        'color': Colors.red,
        'priority': 'High',
        'advice': 'Storm conditions. Avoid field work and secure equipment to prevent damage.',
      });
    } else if (condition.contains('rain')) {
      advice.add({
        'title': 'Field Work Suggestions',
        'icon': Icons.construction,
        'color': Colors.orange,
        'priority': 'Medium',
        'advice': 'Rainy conditions. Limit field work to essential tasks only.',
      });
    } else {
      advice.add({
        'title': 'Field Work Suggestions',
        'icon': Icons.construction,
        'color': Colors.green,
        'priority': 'Low',
        'advice': 'Weather is suitable for field work. Proceed with plowing, weeding, or fertilizing.',
      });
    }

    // Crop Protection Advice
    if (temp > 35) {
      advice.add({
        'title': 'Crop Protection Advice',
        'icon': Icons.shield,
        'color': Colors.redAccent,
        'priority': 'High',
        'advice': 'Extreme heat detected. Use shade nets and increase irrigation to prevent crop stress.',
      });
    } else if (temp < 10) {
      advice.add({
        'title': 'Crop Protection Advice',
        'icon': Icons.shield,
        'color': Colors.orange,
        'priority': 'Medium',
        'advice': 'Cold weather. Protect crops with mulch or row covers to prevent frost damage.',
      });
    } else {
      advice.add({
        'title': 'Crop Protection Advice',
        'icon': Icons.shield,
        'color': Colors.green,
        'priority': 'Low',
        'advice': 'Weather is stable. Maintain regular crop protection measures.',
      });
    }

    return advice;
  }
}