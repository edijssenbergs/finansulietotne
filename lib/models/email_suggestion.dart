// Ieteikums, kas izveidots no pārsūtīta e-pasta
class EmailSuggestion {
  final int id;
  final String name;
  final double? amount;
  final DateTime? nextPayment;
  final String? sender;

  const EmailSuggestion({
    required this.id,
    required this.name,
    this.amount,
    this.nextPayment,
    this.sender,
  });

  factory EmailSuggestion.fromJson(Map<String, dynamic> json) {
    final date = json['next_payment'] as String?;
    return EmailSuggestion(
      id: json['id'] as int,
      name: json['name'] as String,
      amount: (json['amount'] as num?)?.toDouble(),
      nextPayment: date != null ? DateTime.parse(date) : null,
      sender: json['sender'] as String?,
    );
  }
}