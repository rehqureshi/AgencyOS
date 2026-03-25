import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/dashboard_provider.dart';
import '../models/client.dart';

class AddClientScreen extends StatefulWidget {
  final Client? client;

  AddClientScreen({this.client});

  @override
  _AddClientScreenState createState() => _AddClientScreenState();
}

class _AddClientScreenState extends State<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final budgetController = TextEditingController();

  String status = "Running";
  String paymentStatus = "Pending";

  bool loading = false;

  final api = ApiService();

  @override
  void initState() {
    super.initState();

    if (widget.client != null) {
      nameController.text = widget.client!.businessName;
      budgetController.text = widget.client!.monthlyBudget.toString();
      status = widget.client!.status;
      paymentStatus = widget.client!.paymentStatus;
    }
  }

  void saveClient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      loading = true;
    });

    bool success;

    if (widget.client == null) {
      success = await api.addClient(
        nameController.text,
        int.parse(budgetController.text),
        status,
        paymentStatus,
      );
    } else {
      success = await api.updateClient(
        widget.client!.id,
        nameController.text,
        int.parse(budgetController.text),
        status,
        paymentStatus,
      );
    }

    setState(() {
      loading = false;
    });

    if (success) {
      await Provider.of<DashboardProvider>(
        context,
        listen: false,
      ).loadDashboard();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.client == null
                ? "Client created successfully"
                : "Client updated successfully",
          ),
        ),
      );

      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.client == null
                ? "Failed to create client"
                : "Failed to update client",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.client != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit Client" : "Add Client")),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "Business Name",
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Enter business name";
                  }
                  return null;
                },
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: budgetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Monthly Budget",
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Enter budget";
                  }
                  if (int.tryParse(value) == null) {
                    return "Budget must be a number";
                  }
                  return null;
                },
              ),
              SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: status,
                decoration: InputDecoration(
                  labelText: "Client Status",
                  border: OutlineInputBorder(),
                ),
                items: ["Running", "Paused", "Completed"]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  setState(() => status = v!);
                },
              ),
              SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: paymentStatus,
                decoration: InputDecoration(
                  labelText: "Payment Status",
                  border: OutlineInputBorder(),
                ),
                items: ["Pending", "Paid"]
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  setState(() => paymentStatus = v!);
                },
              ),
              SizedBox(height: 30),
              loading
                  ? Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: saveClient,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 15),
                        child: Text(
                          isEdit ? "Update Client" : "Create Client",
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
