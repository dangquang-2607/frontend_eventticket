import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/api_constants.dart';
import '../../../data/api/api_client.dart';

class RevenueReportScreen extends StatefulWidget {
  const RevenueReportScreen({super.key});

  @override
  State<RevenueReportScreen> createState() => _RevenueReportScreenState();
}

class _RevenueReportScreenState extends State<RevenueReportScreen> {
  bool _isLoading = true;
  String? _errorMessage;

  double _totalRevenue = 0;
  int _totalTicketsSold = 0;
  int _totalEvents = 0;

  List<dynamic> _dailyRevenue = [];
  List<dynamic> _revenueByTicketType = [];
  List<dynamic> _revenueByEvent = [];

  // Royal Amethyst theme colors
  static const Color bgColor = Color(0xFFF8FAFC);
  static const Color cardColor = Colors.white;
  static const Color primaryAmethyst = Color(0xFF7C3AED);
  static const Color primaryDark = Color(0xFF6D28D9);
  static const Color accentTeal = Color(0xFF0D9488);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color borderColor = Color(0xFFE2E8F0);

  // Palette colors for charts
  final List<Color> _chartColors = [
    const Color(0xFF7C3AED), // Amethyst
    const Color(0xFF0D9488), // Teal
    const Color(0xFFF59E0B), // Amber
    const Color(0xFFEF4444), // Red
    const Color(0xFF3B82F6), // Blue
    const Color(0xFFEC4899), // Pink
  ];

  @override
  void initState() {
    super.initState();
    _fetchChartData();
  }

  Future<void> _fetchChartData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final endpoint = "${AppConstants.apiBaseUrl}/admin/statistics/revenue-chart";
      final data = await ApiClient.get(endpoint);

      if (data != null && data is Map<String, dynamic>) {
        setState(() {
          _totalRevenue = (data["totalRevenue"] ?? 0.0).toDouble();
          _totalTicketsSold = data["totalTicketsSold"] ?? 0;
          _totalEvents = data["totalEvents"] ?? 0;
          _dailyRevenue = data["dailyRevenue"] ?? [];
          _revenueByTicketType = data["revenueByTicketType"] ?? [];
          _revenueByEvent = data["revenueByEvent"] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = "Dữ liệu thống kê không hợp lệ.";
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          "Báo cáo Doanh thu",
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: primaryAmethyst),
            onPressed: _fetchChartData,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryAmethyst))
          : _errorMessage != null
              ? _buildErrorWidget()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Thống kê tổng quan
                      _buildSummaryCards(),
                      const SizedBox(height: 24),

                      // Biểu đồ đường xu hướng doanh thu hàng ngày
                      _buildDailyRevenueLineChart(),
                      const SizedBox(height: 24),

                      // Hàng chứa Biểu đồ phân bổ loại vé và So sánh sự kiện
                      _buildTicketTypeDistributionChart(),
                      const SizedBox(height: 24),

                      _buildEventRevenueBarChart(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 60, color: Colors.redAccent),
            const SizedBox(height: 16),
            const Text(
              "Không thể tải dữ liệu báo cáo",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? "Lỗi không xác định.",
              style: const TextStyle(color: textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchChartData,
              style: ElevatedButton.styleFrom(backgroundColor: primaryAmethyst, foregroundColor: Colors.white),
              child: const Text("Thử lại"),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final revenueStr = NumberFormat('#,##0', 'vi_VN').format(_totalRevenue);

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 0.95,
      children: [
        _buildStatCard(
          title: "Doanh thu",
          value: "$revenueStr đ",
          icon: Icons.monetization_on,
          gradient: const LinearGradient(colors: [primaryAmethyst, primaryDark]),
        ),
        _buildStatCard(
          title: "Vé bán ra",
          value: _totalTicketsSold.toString(),
          icon: Icons.confirmation_number,
          gradient: const LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF0F766E)]),
        ),
        _buildStatCard(
          title: "Sự kiện",
          value: _totalEvents.toString(),
          icon: Icons.event,
          gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Gradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 1. Biểu đồ đường xu hướng doanh thu
  Widget _buildDailyRevenueLineChart() {
    if (_dailyRevenue.isEmpty) return const SizedBox.shrink();

    // Map data to FlSpot
    final List<FlSpot> spots = [];
    double maxRevenue = 0;
    
    for (int i = 0; i < _dailyRevenue.length; i++) {
      final rev = (_dailyRevenue[i]["revenue"] as num).toDouble();
      spots.add(FlSpot(i.toDouble(), rev));
      if (rev > maxRevenue) maxRevenue = rev;
    }

    if (maxRevenue == 0) maxRevenue = 100000;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.trending_up, color: primaryAmethyst, size: 20),
              SizedBox(width: 8),
              Text(
                "Xu hướng doanh thu (30 ngày qua)",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => const FlLine(color: borderColor, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const Text("0");
                        if (value >= 1000000) {
                          return Text("${(value / 1000000).toStringAsFixed(1)}M");
                        } else if (value >= 1000) {
                          return Text("${(value / 1000).toStringAsFixed(0)}k");
                        }
                        return Text(value.toStringAsFixed(0));
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < _dailyRevenue.length && idx % 6 == 0) {
                          final dateStr = _dailyRevenue[idx]["date"] as String;
                          try {
                            final date = DateTime.parse(dateStr);
                            return Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(DateFormat('dd-MM').format(date), style: const TextStyle(fontSize: 10)),
                            );
                          } catch (_) {
                            return Text(dateStr.substring(5)); // Vd: 06-03
                          }
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (_dailyRevenue.length - 1).toDouble(),
                minY: 0,
                maxY: maxRevenue * 1.15,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: primaryAmethyst,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: primaryAmethyst.withValues(alpha: 0.1),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (spot) => primaryAmethyst,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final idx = spot.x.toInt();
                        final dateStr = _dailyRevenue[idx]["date"] as String;
                        final amount = spot.y;
                        return LineTooltipItem(
                          "$dateStr\n${NumberFormat('#,##0', 'vi_VN').format(amount)} đ",
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 2. Biểu đồ tròn cơ cấu vé bán ra
  Widget _buildTicketTypeDistributionChart() {
    if (_revenueByTicketType.isEmpty) return const SizedBox.shrink();

    // Map to PieChartSectionData
    int totalQty = _revenueByTicketType.fold<int>(0, (sum, item) => sum + (item["quantitySold"] as int));
    
    final List<PieChartSectionData> sections = [];
    for (int i = 0; i < _revenueByTicketType.length; i++) {
      final t = _revenueByTicketType[i];
      final qty = t["quantitySold"] as int;
      final percentage = totalQty > 0 ? (qty / totalQty) * 100 : 0.0;
      final color = _chartColors[i % _chartColors.length];

      sections.add(PieChartSectionData(
        color: color,
        value: qty.toDouble(),
        title: totalQty > 0 ? "${percentage.toStringAsFixed(0)}%" : "0%",
        radius: 40,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      ));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.pie_chart, color: accentTeal, size: 20),
              SizedBox(width: 8),
              Text(
                "Phân bổ loại vé đã bán",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Trực quan Pie Chart
              SizedBox(
                height: 120,
                width: 120,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 30,
                    sections: sections,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              // Chú thích
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(_revenueByTicketType.length, (i) {
                    final t = _revenueByTicketType[i];
                    final color = _chartColors[i % _chartColors.length];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "${t["ticketTypeName"]}: ${t["quantitySold"]} vé",
                              style: const TextStyle(fontSize: 12, color: textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        ],
                      ),
                    );
                  }),
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  // 3. Biểu đồ cột so sánh doanh thu các sự kiện
  Widget _buildEventRevenueBarChart() {
    if (_revenueByEvent.isEmpty) return const SizedBox.shrink();

    // Map to BarChartGroupData
    double maxVal = 0;
    final List<BarChartGroupData> barGroups = [];
    
    for (int i = 0; i < _revenueByEvent.length; i++) {
      final rev = (_revenueByEvent[i]["revenue"] as num).toDouble();
      if (rev > maxVal) maxVal = rev;

      barGroups.add(BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: rev,
            color: primaryAmethyst,
            width: 18,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxVal > 0 ? maxVal : 100000,
              color: borderColor.withValues(alpha: 0.5),
            ),
          )
        ],
      ));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Text(
                "So sánh doanh thu các sự kiện",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: barGroups,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  show: true,
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const Text("0");
                        if (value >= 1000000) {
                          return Text("${(value / 1000000).toStringAsFixed(1)}M");
                        } else if (value >= 1000) {
                          return Text("${(value / 1000).toStringAsFixed(0)}k");
                        }
                        return Text(value.toStringAsFixed(0));
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < _revenueByEvent.length) {
                          final title = _revenueByEvent[idx]["eventTitle"] as String;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: SizedBox(
                              width: 50,
                              child: Text(
                                title,
                                style: const TextStyle(fontSize: 8, overflow: TextOverflow.ellipsis),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => primaryAmethyst,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final title = _revenueByEvent[groupIndex]["eventTitle"] as String;
                      final rev = rod.toY;
                      final tickets = _revenueByEvent[groupIndex]["quantitySold"] as int;
                      return BarTooltipItem(
                        "$title\nDoanh thu: ${NumberFormat('#,##0', 'vi_VN').format(rev)} đ\nSố vé: $tickets",
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
