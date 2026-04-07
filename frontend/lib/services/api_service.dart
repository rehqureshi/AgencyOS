import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl = "https://agencyos-backend-mp84.onrender.com";

  final storage = const FlutterSecureStorage();

  // Common headers function
  Future<Map<String, String>> getHeaders() async {
    final token = await storage.read(key: 'jwt');

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // LOGIN
  Future<String?> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    print("LOGIN STATUS: ${res.statusCode}");
    print("LOGIN BODY: ${res.body}");

    if (res.statusCode == 200) {
      final token = jsonDecode(res.body)['token'];
      await storage.write(key: 'jwt', value: token);
      return token;
    }

    return null;
  }

  // DASHBOARD SUMMARY
  Future<Map<String, dynamic>> getDashboardSummary() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/summary'),
      headers: await getHeaders(),
    );

    print("SUMMARY STATUS: ${res.statusCode}");
    print("SUMMARY BODY: ${res.body}");

    return jsonDecode(res.body);
  }

  // PAYMENT STATUS
  Future<Map<String, dynamic>> getPaymentStatus() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/payment-status'),
      headers: await getHeaders(),
    );

    print("PAYMENT STATUS: ${res.statusCode}");
    print("PAYMENT BODY: ${res.body}");

    return jsonDecode(res.body);
  }

  // CLIENT STATUS
  Future<Map<String, dynamic>> getClientStatus() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/client-status'),
      headers: await getHeaders(),
    );

    print("CLIENT STATUS API: ${res.statusCode}");
    print("CLIENT STATUS BODY: ${res.body}");

    return jsonDecode(res.body);
  }

  // Registering new user.
  Future<bool> register(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    print("REGISTER STATUS: ${res.statusCode}");
    print("REGISTER BODY: ${res.body}");

    return res.statusCode == 200;
  }

  // GET CLIENT LIST
  Future<List> getClients() async {
    final res = await http.get(
      Uri.parse('$baseUrl/clients'),
      headers: await getHeaders(),
    );

    print("CLIENT LIST STATUS: ${res.statusCode}");
    print("CLIENT LIST BODY: ${res.body}");

    return jsonDecode(res.body);
  }

  // delete client
  Future<bool> deleteClient(int id) async {
    final response = await http.delete(
      Uri.parse("$baseUrl/clients/$id"),
      headers: await getHeaders(),
    );

    return response.statusCode == 200;
  }

  // ADD CLIENT
  Future<bool> addClient(
    String name,
    int budget,
    String status,
    String paymentStatus,
  ) async {
    final res = await http.post(
      Uri.parse('$baseUrl/clients'),
      headers: await getHeaders(),
      body: jsonEncode({
        "business_name": name,
        "monthly_budget": budget,
        "status": status,
        "payment_status": paymentStatus,
      }),
    );

    print("ADD CLIENT STATUS: ${res.statusCode}");
    print("ADD CLIENT BODY: ${res.body}");

    return res.statusCode == 200;
  }

  Future<bool> updateClient(
    int id,
    String name,
    int budget,
    String status,
    String paymentStatus,
  ) async {
    final headers = await getHeaders();

    final res = await http.put(
      Uri.parse('$baseUrl/clients/$id'),
      headers: headers,
      body: jsonEncode({
        "business_name": name,
        "monthly_budget": budget,
        "status": status,
        "payment_status": paymentStatus,
      }),
    );

    print("UPDATE CLIENT STATUS: ${res.statusCode}");
    print("UPDATE CLIENT BODY: ${res.body}");

    return res.statusCode == 200;
  }

  Future<List> getBudgetDistribution() async {
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard/budget-distribution'),
      headers: await getHeaders(),
    );

    print("BUDGET DIST STATUS: ${res.statusCode}");
    print("BUDGET DIST BODY: ${res.body}");

    return jsonDecode(res.body);
  }
}
