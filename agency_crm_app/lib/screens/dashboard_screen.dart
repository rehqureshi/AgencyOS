import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';
import 'client_list_screen.dart';

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> summary = {};
  Map<String, dynamic> paymentStatus = {};
  Map<String, dynamic> clientStatus = {};

  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      final dashboard = Provider.of<DashboardProvider>(context, listen: false);

      await dashboard.loadDashboard();

      setState(() {
        summary = {
          "total_clients": dashboard.totalClients,
          "total_budget": dashboard.totalBudget,
        };

        paymentStatus = Map<String, dynamic>.from(dashboard.paymentStatus);
        clientStatus = Map<String, dynamic>.from(dashboard.clientStatus);
      });
    });
  }

  List<BarChartGroupData> buildBudgetBars(List budgetDistribution) {
    if (budgetDistribution.isEmpty) {
      return [
        BarChartGroupData(
          x: 0,
          barRods: [
            BarChartRodData(
              toY: 0,
              width: 24,
              color: Colors.grey,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
        ),
      ];
    }

    int index = 0;

    return budgetDistribution.map((item) {
      final data = BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: (item["monthly_budget"] as num).toDouble(),
            width: 24,
            color: Colors.indigo,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      );

      index++;
      return data;
    }).toList();
  }

  List<PieChartSectionData> buildPieData() {
    if (paymentStatus.isEmpty) {
      return [
        PieChartSectionData(
          value: 1,
          title: "No Data",
          radius: 60,
          color: Colors.grey,
        ),
      ];
    }

    return paymentStatus.entries.map((e) {
      Color pieColor;

      switch (e.key.toString()) {
        case "Paid":
          pieColor = Colors.green;
          break;
        case "Pending":
          pieColor = Colors.orange;
          break;
        default:
          pieColor = Colors.blue;
      }

      return PieChartSectionData(
        value: (e.value as num).toDouble(),
        title: "${e.key}\n${e.value}",
        radius: 70,
        color: pieColor,
        titleStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget bottomTitleWidgets(
    double value,
    TitleMeta meta,
    List budgetDistribution,
  ) {
    final index = value.toInt();

    if (index < 0 || index >= budgetDistribution.length) {
      return SizedBox();
    }

    final fullName = budgetDistribution[index]["business_name"].toString();
    final shortName = fullName.length > 6
        ? "${fullName.substring(0, 6)}.."
        : fullName;

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Transform.rotate(
        angle: -0.4,
        child: Text(
          shortName,
          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = Provider.of<DashboardProvider>(context);
    final budgets = dashboard.budgetDistribution;

    String highestClient = "N/A";
    int highestBudget = 0;
    int avgBudget = 0;

    if (budgets.isNotEmpty) {
      highestClient = budgets.first["business_name"];
      highestBudget = budgets.first["monthly_budget"];

      final total = budgets.fold<int>(
        0,
        (sum, item) => sum + (item["monthly_budget"] as int),
      );

      avgBudget = (total / budgets.length).round();
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset("assets/images/agencyos_logo.png", height: 30),
            SizedBox(width: 10),
            Text("AgencyOS Dashboard"),
          ],
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            /// Summary Cards
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: Card(
                    color: Colors.blue.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 10,
                      ),
                      child: Column(
                        children: [
                          Text(
                            "Total Clients",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.blue.shade800,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            "${summary['total_clients'] ?? 0}",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Card(
                    color: Colors.green.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 10,
                      ),
                      child: Column(
                        children: [
                          Text(
                            "Total Budget",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.green.shade800,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            "₹${summary['total_budget'] ?? 0}",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 16),

            /// Insight Cards
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.purple.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 10,
                      ),
                      child: Column(
                        children: [
                          Text(
                            "Top Client",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.purple.shade800,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            highestClient,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple.shade900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 6),
                          Text(
                            "₹$highestBudget",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.purple.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Card(
                    color: Colors.orange.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 10,
                      ),
                      child: Column(
                        children: [
                          Text(
                            "Average Budget",
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.orange.shade800,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            "₹$avgBudget",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 20),

            /// Clients Page Button
            ElevatedButton.icon(
              icon: Icon(Icons.people),
              label: Text("View Clients"),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ClientListScreen()),
                );

                final dashboard = Provider.of<DashboardProvider>(
                  context,
                  listen: false,
                );

                await dashboard.loadDashboard();

                setState(() {
                  summary = {
                    "total_clients": dashboard.totalClients,
                    "total_budget": dashboard.totalBudget,
                  };

                  paymentStatus = Map<String, dynamic>.from(
                    dashboard.paymentStatus,
                  );

                  clientStatus = Map<String, dynamic>.from(
                    dashboard.clientStatus,
                  );
                });
              },
            ),

            SizedBox(height: 20),

            /// Charts
            Expanded(
              child: Row(
                children: [
                  /// Budget Distribution Chart
                  Expanded(
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Client Budget Distribution",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              "Hover over each bar to see the exact monthly budget for that client.",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                            SizedBox(height: 20),
                            Expanded(
                              child: BarChart(
                                BarChartData(
                                  barGroups: buildBudgetBars(
                                    dashboard.budgetDistribution,
                                  ),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    rightTitles: AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    topTitles: AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) =>
                                            bottomTitleWidgets(
                                              value,
                                              meta,
                                              dashboard.budgetDistribution,
                                            ),
                                      ),
                                    ),
                                  ),
                                  gridData: FlGridData(show: true),
                                  borderData: FlBorderData(show: false),
                                  barTouchData: BarTouchData(
                                    enabled: true,
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipItem:
                                          (group, groupIndex, rod, rodIndex) {
                                            final item = dashboard
                                                .budgetDistribution[group.x];

                                            return BarTooltipItem(
                                              "${item["business_name"]}\n₹${item["monthly_budget"]}",
                                              TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            );
                                          },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 12),

                  /// Payment Status Pie Chart
                  Expanded(
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Payment Status",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              "This chart shows how many clients have paid and how many are still pending.",
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                            SizedBox(height: 20),
                            Expanded(
                              child: PieChart(
                                PieChartData(sections: buildPieData()),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
