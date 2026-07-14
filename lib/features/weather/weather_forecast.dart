import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/providers/weather_provider.dart';

class WeatherForecastScreen extends StatefulWidget {
  const WeatherForecastScreen({Key? key}) : super(key: key);

  @override
  State<WeatherForecastScreen> createState() => _WeatherForecastScreenState();
}

class _WeatherForecastScreenState extends State<WeatherForecastScreen> {
  final Map<int, bool> _expanded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<WeatherProvider>(context, listen: false);
      if (provider.forecast.isEmpty) {
        provider.fetchForecast(7);
      }
    });
  }

  Future<void> _refreshForecast() async {
    final provider = Provider.of<WeatherProvider>(context, listen: false);
    await provider.fetchForecast(7);
  }

  void _showCitySearchDialog() {
    final provider = Provider.of<WeatherProvider>(context, listen: false);
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search City'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter city name',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.fetchWeatherByCity(controller.text.trim());
              await provider.fetchForecast(7);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _shareForecast(WeatherProvider provider) {
    if (provider.forecast.isEmpty) return;
    final buffer = StringBuffer();
    buffer.writeln('7-Day Weather Forecast for ${provider.location}:\n');
    for (var day in provider.forecast) {
      final date = DateFormat('EEE, MMM d').format(day.date);
      buffer.writeln(
          '$date: ${day.condition} - ${day.temperature.toStringAsFixed(1)}°C, Humidity: ${day.humidity.toInt()}%, Wind: ${day.windSpeed.toInt()} km/h');
    }
    Share.share(buffer.toString());
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WeatherProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('7-Day Forecast'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showCitySearchDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshForecast,
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareForecast(provider),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF81C784), Color(0xFF388E3C)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _refreshForecast,
          child: provider.isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : provider.error != null
              ? _buildErrorState(provider.error!)
              : provider.forecast.isEmpty
              ? _buildNoDataState()
              : _buildForecastList(provider, theme),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 64),
            const SizedBox(height: 16),
            Text(
              'Error: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _refreshForecast,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDataState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, color: Colors.white, size: 64),
            const SizedBox(height: 16),
            const Text(
              'No forecast data available',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _refreshForecast,
              icon: const Icon(Icons.refresh),
              label: const Text('Fetch Forecast'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastList(WeatherProvider provider, ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: provider.forecast.length,
      itemBuilder: (context, index) {
        final day = provider.forecast[index];
        final date = DateFormat('EEE, MMM d').format(day.date);
        final fullDate = DateFormat('EEEE, MMMM d, yyyy').format(day.date);
        final expanded = _expanded[index] ?? false;
        final tempColor = day.temperature > 30
            ? Colors.redAccent
            : day.temperature < 15
            ? Colors.blueAccent
            : Colors.green;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(bottom: 12),
          child: Card(
            color: Colors.white.withOpacity(0.95),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 6,
            child: ExpansionTile(
              initiallyExpanded: expanded,
              onExpansionChanged: (value) {
                setState(() {
                  _expanded[index] = value;
                });
              },
              leading: Text(
                provider.getWeatherIcon(day.condition),
                style: const TextStyle(fontSize: 36),
              ),
              title: Text(
                date,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              subtitle: Text(
                day.condition,
                style: const TextStyle(color: Colors.grey),
              ),
              childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTempColumn('Temp', '${day.temperature.toStringAsFixed(1)}°C', tempColor),
                    _buildTempColumn('Humidity', '${day.humidity.toInt()}%', Colors.blue),
                    _buildTempColumn('Wind', '${day.windSpeed.toInt()} km/h', Colors.orange),
                    _buildTempColumn('Rain', '${day.precipitation.toInt()} mm', Colors.indigo),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 300),
                  crossFadeState: expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    children: [
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildDetailItem(Icons.wb_sunny, 'Sunrise',
                              DateFormat('hh:mm a').format(day.sunrise.toLocal())),
                          _buildDetailItem(Icons.nights_stay, 'Sunset',
                              DateFormat('hh:mm a').format(day.sunset.toLocal())),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildDetailItem(Icons.wb_iridescent, 'UV Index',
                              day.uvIndex.toStringAsFixed(1)),
                          _buildDetailItem(Icons.speed, 'Pressure',
                              '${day.pressure.toInt()} hPa'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        fullDate,
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTempColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.green),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}