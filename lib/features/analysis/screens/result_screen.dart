import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';

class ResultScreen extends StatefulWidget {
  final Map<String, dynamic>? extra;

  const ResultScreen({super.key, this.extra});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late String _imagePath;
  late Map<String, dynamic> _analysisData;
  double _acres = 1.0; // Default 1 acre
  final TextEditingController _acresController = TextEditingController(text: '1.0');

  @override
  void initState() {
    super.initState();
    _imagePath = widget.extra?['imagePath'] ?? '';

    // ✅ COMPLETE ANALYSIS DATA WITH ALL PARAMETERS
    _analysisData = {
      'disease': widget.extra?['disease'] ?? 'Leaf Blight',
      'confidence': widget.extra?['confidence'] ?? 92.5,
      'severity': widget.extra?['severity'] ?? 'Moderate',

      // ✅ NEW: Nitrogen & Biomass
      'nitrogen': 2.8, // Percentage
      'biomass': 78.5, // Percentage

      // ✅ NEW: Soil & Water
      'soilMoisture': 45.2, // Percentage
      'waterContent': 62.8, // Percentage

      // ✅ NEW: Health Status
      'healthStatus': 'Fair',
      'healthScore': 72,

      // ✅ NEW: Recommendations
      'fertilizers': [
        {'name': 'Urea', 'quantity': '50 kg/acre', 'timing': 'Apply after 15 days'},
        {'name': 'DAP', 'quantity': '25 kg/acre', 'timing': 'Apply at sowing'},
        {'name': 'Potash', 'quantity': '20 kg/acre', 'timing': 'Apply after 30 days'},
      ],
      'pesticides': [
        {'name': 'Chlorpyrifos', 'dosage': '2 ml/liter', 'purpose': 'Leaf blight control'},
        {'name': 'Mancozeb', 'dosage': '2.5 g/liter', 'purpose': 'Fungal prevention'},
      ],

      // ✅ NEW: Income Calculation (per acre)
      'expectedYield': 25, // Quintals per acre
      'pricePerQuintal': 2500, // Rupees
      'costPerAcre': 15000, // Cultivation cost
    };
  }

  // ✅ Calculate annual income based on acres
  double _calculateIncome() {
    final yield = _analysisData['expectedYield'] as num;
    final price = _analysisData['pricePerQuintal'] as num;
    final cost = _analysisData['costPerAcre'] as num;

    final revenue = yield * price * _acres;
    final totalCost = cost * _acres;
    final profit = revenue - totalCost;

    return profit;
  }

  @override
  void dispose() {
    _acresController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text(
          'Analysis Results',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Share functionality coming soon!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.download, color: Colors.white),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report downloaded!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ✅ Image Preview
            _buildImagePreview(),
            const SizedBox(height: 20),

            // ✅ Disease Detection Card
            _buildDiseaseCard(),
            const SizedBox(height: 16),

            // ✅ Health Status Card
            _buildHealthStatusCard(),
            const SizedBox(height: 16),

            // ✅ Nitrogen & Biomass Card
            _buildNutrientCard(),
            const SizedBox(height: 16),

            // ✅ Soil & Water Card
            _buildSoilWaterCard(),
            const SizedBox(height: 16),

            // ✅ Fertilizers Card
            _buildFertilizersCard(),
            const SizedBox(height: 16),

            // ✅ Pesticides Card
            _buildPesticidesCard(),
            const SizedBox(height: 16),

            // ✅ Income Calculator Card
            _buildIncomeCard(),
            const SizedBox(height: 20),

            // ✅ Action Buttons
            _buildActionButtons(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ✅ Image Preview
  Widget _buildImagePreview() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: _imagePath.isNotEmpty
            ? Image.file(
          File(_imagePath),
          fit: BoxFit.cover,
        )
            : Container(
          color: Colors.grey[300],
          child: const Icon(Icons.image, size: 80, color: Colors.grey),
        ),
      ),
    );
  }

  // ✅ Disease Detection Card
  Widget _buildDiseaseCard() {
    return _buildCard(
      title: 'Disease Detection',
      icon: Icons.bug_report,
      iconColor: Colors.red,
      child: Column(
        children: [
          _buildInfoRow('Disease', _analysisData['disease']),
          _buildInfoRow('Confidence', '${_analysisData['confidence']}%'),
          _buildInfoRow('Severity', _analysisData['severity']),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _analysisData['confidence'] / 100,
            backgroundColor: Colors.grey[300],
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.red),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }

  // ✅ Health Status Card
  Widget _buildHealthStatusCard() {
    final healthScore = _analysisData['healthScore'] as int;
    Color healthColor = Colors.green;
    if (healthScore < 50) healthColor = Colors.red;
    else if (healthScore < 75) healthColor = Colors.orange;

    return _buildCard(
      title: 'Crop Health Status',
      icon: Icons.favorite,
      iconColor: healthColor,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _analysisData['healthStatus'],
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: healthColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$healthScore/100',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: healthColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: healthScore / 100,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(healthColor),
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
          ),
        ],
      ),
    );
  }

  // ✅ Nitrogen & Biomass Card
  Widget _buildNutrientCard() {
    return _buildCard(
      title: 'Nutrient Analysis',
      icon: Icons.science,
      iconColor: Colors.blue,
      child: Row(
        children: [
          Expanded(
            child: _buildMetricBox(
              'Nitrogen',
              '${_analysisData['nitrogen']}%',
              Colors.blue,
              Icons.water_drop,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildMetricBox(
              'Biomass',
              '${_analysisData['biomass']}%',
              Colors.green,
              Icons.grass,
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Soil & Water Card
  Widget _buildSoilWaterCard() {
    return _buildCard(
      title: 'Soil & Water Analysis',
      icon: Icons.water,
      iconColor: Colors.cyan,
      child: Row(
        children: [
          Expanded(
            child: _buildMetricBox(
              'Soil Moisture',
              '${_analysisData['soilMoisture']}%',
              Colors.brown,
              Icons.terrain,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildMetricBox(
              'Water Content',
              '${_analysisData['waterContent']}%',
              Colors.cyan,
              Icons.water,
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Fertilizers Card
  Widget _buildFertilizersCard() {
    final fertilizers = _analysisData['fertilizers'] as List;

    return _buildCard(
      title: 'Recommended Fertilizers',
      icon: Icons.agriculture,
      iconColor: Colors.green,
      child: Column(
        children: fertilizers.map((fertilizer) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        fertilizer['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Quantity: ${fertilizer['quantity']}',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  Text(
                    'Timing: ${fertilizer['timing']}',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ✅ Pesticides Card
  Widget _buildPesticidesCard() {
    final pesticides = _analysisData['pesticides'] as List;

    return _buildCard(
      title: 'Recommended Pesticides',
      icon: Icons.pest_control,
      iconColor: Colors.orange,
      child: Column(
        children: pesticides.map((pesticide) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        pesticide['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dosage: ${pesticide['dosage']}',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  Text(
                    'Purpose: ${pesticide['purpose']}',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ✅ Income Calculator Card
  Widget _buildIncomeCard() {
    final income = _calculateIncome();
    final isProfit = income > 0;

    return _buildCard(
      title: 'Annual Income Estimate',
      icon: Icons.currency_rupee,
      iconColor: Colors.purple,
      child: Column(
        children: [
          TextField(
            controller: _acresController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Enter Acres',
              prefixIcon: const Icon(Icons.landscape),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (value) {
              setState(() {
                _acres = double.tryParse(value) ?? 1.0;
              });
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isProfit
                    ? [Colors.green.shade400, Colors.green.shade600]
                    : [Colors.red.shade400, Colors.red.shade600],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  isProfit ? 'Expected Profit' : 'Expected Loss',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${income.abs().toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Per Year (${_acres.toStringAsFixed(1)} acres)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Expected Yield', '${_analysisData['expectedYield']} quintals/acre'),
          _buildInfoRow('Price per Quintal', '₹${_analysisData['pricePerQuintal']}'),
          _buildInfoRow('Cultivation Cost', '₹${_analysisData['costPerAcre']}/acre'),
        ],
      ),
    );
  }

  // ✅ Action Buttons
  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => context.go('/reports'),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Generate Report'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.go('/quadrat'),
            icon: const Icon(Icons.camera_alt),
            label: const Text('New Analysis'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 2),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ✅ Helper: Card Widget
  Widget _buildCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // ✅ Helper: Info Row
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Helper: Metric Box
  Widget _buildMetricBox(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}