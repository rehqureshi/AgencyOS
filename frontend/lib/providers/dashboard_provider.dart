import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DashboardProvider extends ChangeNotifier {
  final api = ApiService();

  int totalClients = 0;
  int totalBudget = 0;

  Map paymentStatus = {};
  Map clientStatus = {};
  List budgetDistribution = [];

  Future<void> loadDashboard() async {
    try {
      final summary = await api.getDashboardSummary();
      final payment = await api.getPaymentStatus();
      final client = await api.getClientStatus();
      final budgetData = await api.getBudgetDistribution();

      totalClients = summary["total_clients"] ?? 0;
      totalBudget = summary["total_budget"] ?? 0;

      paymentStatus = payment;
      clientStatus = client;
      budgetDistribution = budgetData;

      notifyListeners();
    } catch (e) {
      totalClients = 0;
      totalBudget = 0;
      paymentStatus = {};
      clientStatus = {};
      budgetDistribution = [];

      notifyListeners();
    }
  }

  void resetDashboard() {
    totalClients = 0;
    totalBudget = 0;
    paymentStatus = {};
    clientStatus = {};
    budgetDistribution = [];
    notifyListeners();
  }
}
