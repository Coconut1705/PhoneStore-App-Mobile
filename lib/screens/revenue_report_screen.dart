import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/order_service.dart';
import '../widgets/m3_glass_card.dart';

class RevenueReportScreen extends StatefulWidget {
  const RevenueReportScreen({super.key});

  @override
  State<RevenueReportScreen> createState() => _RevenueReportScreenState();
}

enum ReportPeriod { weekly, monthly, yearly }

class _RevenueReportScreenState extends State<RevenueReportScreen> {
  final OrderService _orderService = OrderService();
  bool _isLoading = true;
  double _totalRevenue = 0;
  List<Map<String, dynamic>> _completedOrders = [];

  // Dữ liệu cho biểu đồ
  List<MapEntry<String, double>> _chartData = [];
  double _maxChartValue = 0;

  // Lựa chọn hiện tại (Mặc định là 7 ngày)
  ReportPeriod _selectedPeriod = ReportPeriod.weekly;

  @override
  void initState() {
    super.initState();
    _fetchAndCalculate();
  }

  Future<void> _fetchAndCalculate() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final orders = await _orderService.getOrders(userId: null);

    final completed = orders.where((o) {
      final status = (o['status'] ?? o['Status'] ?? '').toString().toLowerCase();
      return status == 'completed';
    }).toList();

    double sumTotal = 0;
    Map<String, double> revenueMap = {};
    DateTime now = DateTime.now();

    if (_selectedPeriod == ReportPeriod.weekly) {
      for (int i = 6; i >= 0; i--) {
        String key = DateFormat('dd/MM').format(now.subtract(Duration(days: i)));
        revenueMap[key] = 0.0;
      }
    } else if (_selectedPeriod == ReportPeriod.monthly) {
      for (int i = 29; i >= 0; i--) {
        String key = DateFormat('dd/MM').format(now.subtract(Duration(days: i)));
        revenueMap[key] = 0.0;
      }
    } else if (_selectedPeriod == ReportPeriod.yearly) {
      for (int i = 11; i >= 0; i--) {
        DateTime date = DateTime(now.year, now.month - i, 1);
        String key = DateFormat('MM/yy').format(date);
        revenueMap[key] = 0.0;
      }
    }

    for (var order in completed) {
      double amount = double.tryParse((order['totalAmount'] ?? 0).toString()) ?? 0;
      sumTotal += amount;

      String? dateStr = order['orderDate']?.toString() ?? order['OrderDate']?.toString();
      if (dateStr != null) {
        DateTime? orderDate = DateTime.tryParse(dateStr);
        if (orderDate != null) {
          String key = "";
          if (_selectedPeriod == ReportPeriod.yearly) {
            key = DateFormat('MM/yy').format(orderDate);
          } else {
            key = DateFormat('dd/MM').format(orderDate);
          }

          if (revenueMap.containsKey(key)) {
            revenueMap[key] = (revenueMap[key] ?? 0) + amount;
          }
        }
      }
    }

    double maxVal = 0;
    for (var v in revenueMap.values) {
      if (v > maxVal) maxVal = v;
    }

    if (mounted) {
      setState(() {
        _completedOrders = completed;
        _totalRevenue = sumTotal;
        _chartData = revenueMap.entries.toList();
        _maxChartValue = (maxVal == 0) ? 1000000 : maxVal * 1.3;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F12) : const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text("Báo cáo doanh thu", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _fetchAndCalculate,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 1. THẺ TỔNG QUAN
              M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Text("TỔNG DOANH THU",
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
                      const SizedBox(height: 10),
                      Text(formatCurrency.format(_totalRevenue),
                          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                      const Divider(height: 30),
                      _buildRow("Đơn hoàn tất:", "${_completedOrders.length} đơn"),
                      const SizedBox(height: 8),
                      _buildRow("Thuế ước tính (10%):", formatCurrency.format(_totalRevenue * 0.1), isRed: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 2. Ô BIỂU ĐỒ TÍCH HỢP BỘ LỌC
              M3GlassCard(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Header của biểu đồ chứa bộ lọc
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Biểu đồ", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          _buildChartFilter(colorScheme),
                        ],
                      ),
                      const SizedBox(height: 30),
                      SizedBox(
                        height: 220,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: _maxChartValue,
                            barTouchData: BarTouchData(
                              touchTooltipData: BarTouchTooltipData(
                                getTooltipColor: (group) => colorScheme.primary,
                                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                  return BarTooltipItem(
                                    formatCurrency.format(rod.toY),
                                    const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                  );
                                },
                              ),
                            ),
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 30,
                                  getTitlesWidget: (value, meta) {
                                    int index = value.toInt();
                                    if (index < 0 || index >= _chartData.length) return const SizedBox();
                                    if (_selectedPeriod == ReportPeriod.monthly && index % 5 != 0) return const SizedBox();
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        _chartData[index].key,
                                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: _chartData.asMap().entries.map((e) {
                              return BarChartGroupData(
                                x: e.key,
                                barRods: [
                                  BarChartRodData(
                                    toY: e.value.value,
                                    gradient: LinearGradient(
                                      colors: [
                                        colorScheme.primary,
                                        colorScheme.primary.withOpacity(0.4),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    width: _selectedPeriod == ReportPeriod.monthly ? 6 : 14,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                    backDrawRodData: BackgroundBarChartRodData(
                                      show: true,
                                      toY: _maxChartValue,
                                      color: colorScheme.primary.withOpacity(0.05),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // 3. DANH SÁCH CHI TIẾT
              const Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Các giao dịch gần đây", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _completedOrders.length > 10 ? 10 : _completedOrders.length,
                itemBuilder: (context, index) {
                  final order = _completedOrders[index];
                  final amount = double.tryParse((order['totalAmount'] ?? 0).toString()) ?? 0;
                  final dateStr = order['orderDate']?.toString() ?? order['OrderDate']?.toString();
                  final date = DateTime.tryParse(dateStr ?? "") ?? DateTime.now();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: colorScheme.outlineVariant.withOpacity(0.5)),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.withOpacity(0.1),
                        child: const Icon(Icons.check_rounded, color: Colors.green, size: 20),
                      ),
                      title: Text("Đơn hàng #${order['id']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(date)),
                      trailing: Text(formatCurrency.format(amount),
                          style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget bộ lọc tích hợp trong ô biểu đồ
  Widget _buildChartFilter(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _filterItem("7N", ReportPeriod.weekly, colorScheme),
          _filterItem("30N", ReportPeriod.monthly, colorScheme),
          _filterItem("12T", ReportPeriod.yearly, colorScheme),
        ],
      ),
    );
  }

  Widget _filterItem(String label, ReportPeriod period, ColorScheme colorScheme) {
    bool isSelected = _selectedPeriod == period;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPeriod = period;
          _fetchAndCalculate();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isRed = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 15)),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isRed ? Colors.red : null)),
      ],
    );
  }
}