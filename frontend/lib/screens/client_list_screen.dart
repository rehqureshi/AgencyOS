import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/client.dart';
import '../screens/add_client_screen.dart';
import '../providers/dashboard_provider.dart';
import 'package:provider/provider.dart';

class ClientListScreen extends StatefulWidget {
  @override
  _ClientListScreenState createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  final api = ApiService();
  final TextEditingController searchController = TextEditingController();

  List<Client> clients = [];
  List<Client> filteredClients = [];

  String selectedPaymentFilter = "All";

  @override
  void initState() {
    super.initState();
    loadClients();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void loadClients() async {
    final data = await api.getClients();

    final loadedClients = data.map((c) => Client.fromJson(c)).toList();

    setState(() {
      clients = loadedClients;
      applyFilters();
    });
  }

  void applyFilters() {
    final query = searchController.text.toLowerCase().trim();

    setState(() {
      filteredClients = clients.where((client) {
        final businessName = client.businessName.toLowerCase();
        final status = client.status.toLowerCase();
        final paymentStatus = client.paymentStatus.toLowerCase();

        final matchesSearch =
            query.isEmpty ||
            businessName.contains(query) ||
            status.contains(query) ||
            paymentStatus.contains(query);

        final matchesPaymentFilter =
            selectedPaymentFilter == "All" ||
            paymentStatus == selectedPaymentFilter.toLowerCase();

        return matchesSearch && matchesPaymentFilter;
      }).toList();
    });
  }

  Future<void> deleteClient(int index) async {
    final removedClient = filteredClients[index];

    setState(() {
      filteredClients.removeAt(index);
      clients.removeWhere((client) => client.id == removedClient.id);
    });

    bool success = await api.deleteClient(removedClient.id);

    if (!success) {
      loadClients();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to delete client")));
      return;
    }

    final dashboard = Provider.of<DashboardProvider>(context, listen: false);

    await dashboard.loadDashboard();
  }

  Widget buildFilterChip(String label) {
    final isSelected = selectedPaymentFilter == label;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            selectedPaymentFilter = label;
          });
          applyFilters();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Clients")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                applyFilters();
              },
              decoration: InputDecoration(
                hintText: "Search clients...",
                prefixIcon: Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          applyFilters();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                children: [
                  buildFilterChip("All"),
                  buildFilterChip("Paid"),
                  buildFilterChip("Pending"),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: filteredClients.isEmpty
                ? Center(
                    child: Text(
                      "No clients found",
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredClients.length,
                    itemBuilder: (context, index) {
                      final c = filteredClients[index];

                      return Card(
                        margin: EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 3,
                        child: ListTile(
                          title: Text(
                            c.businessName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 4),
                              Text("Budget: ₹${c.monthlyBudget}"),
                              SizedBox(height: 6),
                              Row(
                                children: [
                                  Chip(
                                    label: Text(c.status),
                                    backgroundColor: c.status == "Running"
                                        ? Colors.green.shade200
                                        : c.status == "Paused"
                                        ? Colors.orange.shade200
                                        : Colors.grey.shade300,
                                  ),
                                  SizedBox(width: 6),
                                  Chip(
                                    label: Text(c.paymentStatus),
                                    backgroundColor: c.paymentStatus == "Paid"
                                        ? Colors.green.shade300
                                        : Colors.red.shade300,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: SizedBox(
                            width: 96,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AddClientScreen(client: c),
                                      ),
                                    );

                                    if (result == true) {
                                      loadClients();
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    await deleteClient(index);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AddClientScreen()),
          );

          if (result == true) {
            loadClients();
          }
        },
      ),
    );
  }
}
