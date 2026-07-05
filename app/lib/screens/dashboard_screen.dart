import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/hydro_provider.dart';
import '../widgets/gauge_widget.dart';
import '../widgets/pump_control_card.dart';
import 'auto_dosing_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgPrimary,
      body: SafeArea(
        child: Consumer<HydroProvider>(
          builder: (context, provider, _) {
            // Show snackbar for messages
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (provider.message != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      provider.message!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    backgroundColor: const Color(0xFF2D3748),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
                provider.clearMessage();
              }
            });

            return CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(child: _buildHeader(provider)),

                // Status Badges
                SliverToBoxAdapter(child: _buildBadges(provider)),

                // Gauges
                SliverToBoxAdapter(child: _buildGauges(provider)),

                // Chart
                SliverToBoxAdapter(child: _buildChart(provider)),

                // Pump Controls
                SliverToBoxAdapter(child: _buildControls(provider)),

                // Footer
                SliverToBoxAdapter(child: _buildFooter(provider)),

                // Bottom padding
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(HydroProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.bgSecondary,
        border: Border(
          bottom: BorderSide(color: AppColors.borderPrimary),
        ),
      ),
      child: Row(
        children: [
          // Logo
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.accentGreen, width: 2),
            ),
            child: const Icon(
              Icons.water_drop,
              color: AppColors.accentGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),

          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HIDROPONIK KALE CERDAS',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Teknologi Rekayasa Perangkat Lunak',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Auto-dosing quick nav button
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const AutoDosingScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: provider.autoConfig.enabled
                    ? const Color(0xFF00E676).withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: provider.autoConfig.enabled
                      ? const Color(0xFF00E676).withValues(alpha: 0.35)
                      : Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_mode_rounded,
                    size: 13,
                    color: provider.autoConfig.enabled
                        ? const Color(0xFF00E676)
                        : Colors.white38,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    provider.autoConfig.enabled
                        ? provider.autoMachineState.statusLabel
                        : 'Auto OFF',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: provider.autoConfig.enabled
                          ? const Color(0xFF00E676)
                          : Colors.white38,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Connection indicator
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: provider.isConnected
                  ? AppColors.accentGreen
                  : AppColors.accentRed,
              boxShadow: [
                BoxShadow(
                  color: (provider.isConnected
                          ? AppColors.accentGreen
                          : AppColors.accentRed)
                      .withValues(alpha: 0.5),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadges(HydroProvider provider) {
    final data = provider.sensorData;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _badge(
            '● pH ${data.isPhOptimal ? "Optimal" : "Warning"} (${data.ph.toStringAsFixed(1)})',
            data.isPhOptimal ? AppColors.accentGreen : AppColors.accentRed,
          ),
          _badge(
            '● EC ${data.isEcBalanced ? "Balanced" : "Warning"} (${data.ec.toStringAsFixed(1)} mS/cm)',
            data.isEcBalanced ? AppColors.accentCyan : AppColors.accentRed,
          ),
          _badge(
            '● ${provider.isConnected ? "Cloud Connected" : "Offline"}',
            provider.isConnected ? AppColors.accentGreen : AppColors.accentRed,
          ),
          if (provider.autoConfig.enabled)
            _badge(
              '⚡ ${provider.autoMachineState.statusEmoji} ${provider.autoMachineState.statusLabel}',
              const Color(0xFF00B0FF),
            ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildGauges(HydroProvider provider) {
    final data = provider.sensorData;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 240, // Fixed height to prevent overflow
        ),
        children: [
          GaugeWidget(
            title: 'PH LEVEL',
            value: data.ph,
            min: 0,
            max: 14,
            optimalMin: 5.5,
            optimalMax: 6.5,
            unit: '',
            status: data.phStatus,
            icon: Icons.science,
          ),
          GaugeWidget(
            title: 'EC / NUTRIENT',
            value: data.ec,
            min: 0,
            max: 5,
            optimalMin: 1.2,
            optimalMax: 2.0,
            unit: 'mS/cm',
            status: data.ecStatus,
            icon: Icons.bolt,
          ),
          GaugeWidget(
            title: 'TEMPERATURE',
            value: data.temp,
            min: 10,
            max: 40,
            optimalMin: 20,
            optimalMax: 28,
            unit: '°C',
            status: data.tempStatus,
            icon: Icons.thermostat,
          ),
          GaugeWidget(
            title: 'WATER LEVEL',
            value: data.waterLevel.toDouble(),
            min: 0,
            max: 100,
            optimalMin: 60,
            optimalMax: 100,
            unit: '%',
            status: data.waterStatus,
            icon: Icons.water_drop,
          ),
        ],
      ),
    );
  }

  Widget _buildChart(HydroProvider provider) {
    final history = provider.history;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderPrimary),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'HISTORIS PH & EC (24 JAM)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    _legendDot(AppColors.accentBlue, 'pH'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.accentYellow, 'EC'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Chart
            SizedBox(
              height: 200,
              child: history.isEmpty
                  ? const Center(
                      child: Text(
                        'Memuat data...',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: true,
                          horizontalInterval: 1,
                          verticalInterval: 4,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.white.withValues(alpha: 0.04),
                            strokeWidth: 1,
                          ),
                          getDrawingVerticalLine: (value) => FlLine(
                            color: Colors.white.withValues(alpha: 0.04),
                            strokeWidth: 1,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 4,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx >= 0 && idx < history.length) {
                                  final h = history[idx].timestamp.hour;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      '${h.toString().padLeft(2, '0')}:00',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              reservedSize: 28,
                              getTitlesWidget: (value, meta) {
                                return Text(
                                  value.toInt().toString(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        minY: 0,
                        maxY: 8,
                        lineBarsData: [
                          // pH Line
                          LineChartBarData(
                            spots: history
                                .asMap()
                                .entries
                                .map((e) => FlSpot(
                                      e.key.toDouble(),
                                      e.value.ph,
                                    ))
                                .toList(),
                            color: AppColors.accentBlue,
                            barWidth: 2,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.accentBlue.withValues(alpha: 0.08),
                            ),
                            isCurved: true,
                            curveSmoothness: 0.3,
                          ),
                          // EC Line
                          LineChartBarData(
                            spots: history
                                .asMap()
                                .entries
                                .map((e) => FlSpot(
                                      e.key.toDouble(),
                                      e.value.ec,
                                    ))
                                .toList(),
                            color: AppColors.accentYellow,
                            barWidth: 2,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.accentYellow
                                  .withValues(alpha: 0.05),
                            ),
                            isCurved: true,
                            curveSmoothness: 0.3,
                          ),
                        ],
                        // Optimal range band
                        rangeAnnotations: RangeAnnotations(
                          horizontalRangeAnnotations: [
                            HorizontalRangeAnnotation(
                              y1: 5.5,
                              y2: 6.5,
                              color: AppColors.accentGreen.withValues(alpha: 0.06),
                            ),
                          ],
                        ),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => AppColors.bgCard,
                            tooltipRoundedRadius: 8,
                            tooltipBorder: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                            getTooltipItems: (spots) {
                              return spots.map((spot) {
                                final color = spot.barIndex == 0
                                    ? AppColors.accentBlue
                                    : AppColors.accentYellow;
                                final label = spot.barIndex == 0 ? 'pH' : 'EC';
                                return LineTooltipItem(
                                  '$label: ${spot.y.toStringAsFixed(1)}',
                                  TextStyle(
                                    color: color,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              }).toList();
                            },
                          ),
                        ),
                      ),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildControls(HydroProvider provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderPrimary),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'KONTROL AKTUATOR ',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text: '(Override)',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PumpControlCard(
              name: 'Pompa Sirkulasi',
              description: 'Pompa celup akuarium',
              icon: Icons.waves,
              iconColor: AppColors.accentGreen,
              isOn: provider.pumpState.circulation,
              onToggle: (v) => provider.togglePump('circulation', v),
            ),
            const SizedBox(height: 6),
            PumpControlCard(
              name: 'pH Up Pump',
              description: 'Pompa larutan pH Up',
              icon: Icons.arrow_upward,
              iconColor: AppColors.accentPurple,
              isOn: provider.pumpState.phUp,
              isDosePump: true,
              onToggle: (v) => provider.togglePump('phUp', v),
            ),
            const SizedBox(height: 6),
            PumpControlCard(
              name: 'pH Down Pump',
              description: 'Pompa larutan pH Down',
              icon: Icons.arrow_downward,
              iconColor: AppColors.accentBlue,
              isOn: provider.pumpState.phDown,
              isDosePump: true,
              onToggle: (v) => provider.togglePump('phDown', v),
            ),
            const SizedBox(height: 6),
            PumpControlCard(
              name: 'Nutrisi A+B Pump',
              description: 'Peristaltik · Dosis 100ml',
              icon: Icons.opacity,
              iconColor: AppColors.accentGreen,
              isOn: provider.pumpState.nutrient,
              isDosePump: true,
              onToggle: (v) => provider.togglePump('nutrient', v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter(HydroProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (!provider.isConnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.accentRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.accentRed.withValues(alpha: 0.15),
                ),
              ),
              child: const Text(
                'Offline',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentRed,
                ),
              ),
            )
          else
            const SizedBox.shrink(),
          // Navigate to Smart System
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const AutoDosingScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF0D47A1)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.auto_mode_rounded,
                      color: Colors.white, size: 12),
                  SizedBox(width: 5),
                  Text(
                    'Sistem Cerdas',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            'PantauHidro v2.0',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
