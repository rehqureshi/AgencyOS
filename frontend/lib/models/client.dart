class Client {
  final int id;
  final String businessName;
  final int monthlyBudget;
  final String status;
  final String paymentStatus;

  Client({
    required this.id,
    required this.businessName,
    required this.monthlyBudget,
    required this.status,
    required this.paymentStatus,
  });

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'],
      businessName: json['business_name'],
      monthlyBudget: json['monthly_budget'],
      status: json['status'],
      paymentStatus: json['payment_status'],
    );
  }
}
