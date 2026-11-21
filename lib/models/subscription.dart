// Pieejamās kategorijas
const List<String> subscriptionCategories = [
  'Izklaide',
  'Veselība',
  'Mākonis',
  'Cits',
];

// Viens abonements
class Subscription {
  final int? id;
  final String name;
  final double amount;
  final DateTime nextPayment;
  final bool rarelyUsed;
  final String category;

  const Subscription({
    this.id,
    required this.name,
    required this.amount,
    required this.nextPayment,
    this.rarelyUsed = false,
    this.category = 'Cits',
  });

  // No servera atbildes (JSON)
  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      id: json['id'] as int?,
      name: json['name'] as String,
      amount: double.parse(json['amount'].toString()),
      nextPayment: DateTime.parse(json['next_payment'].toString()),
      rarelyUsed: json['rarely_used'] == true || json['rarely_used'] == 1,
      category: (json['category'] as String?) ?? 'Cits',
    );
  }

  // Uz serveri (JSON)
  Map<String, dynamic> toJson() {
    final m = nextPayment.month.toString().padLeft(2, '0');
    final d = nextPayment.day.toString().padLeft(2, '0');
    return {
      'name': name,
      'amount': amount,
      'next_payment': '${nextPayment.year}-$m-$d',
      'rarely_used': rarelyUsed,
      'category': category,
    };
  }

  // Izveido kopiju ar mainītām vērtībām
  Subscription copyWith({
    int? id,
    String? name,
    double? amount,
    DateTime? nextPayment,
    bool? rarelyUsed,
    String? category,
  }) {
    return Subscription(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      nextPayment: nextPayment ?? this.nextPayment,
      rarelyUsed: rarelyUsed ?? this.rarelyUsed,
      category: category ?? this.category,
    );
  }

  // Cik dienu līdz nākamajam maksājumam
  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final payDay =
        DateTime.utc(nextPayment.year, nextPayment.month, nextPayment.day);
    return payDay.difference(today).inDays;
  }

  // Summa formātā €11,99
  String get amountText => '€${amount.toStringAsFixed(2).replaceAll('.', ',')}';

  // Datums formātā 28.09.2026.
  String get dateText {
    final d = nextPayment.day.toString().padLeft(2, '0');
    final m = nextPayment.month.toString().padLeft(2, '0');
    return '$d.$m.${nextPayment.year}.';
  }
}

// Izdomāti dati (vairs netiek izmantoti lietotnē)
List<Subscription> demoSubscriptions() {
  final now = DateTime.now();
  return [
    Subscription(
      name: 'Netflix',
      amount: 11.99,
      nextPayment: now.add(const Duration(days: 2)),
      category: 'Izklaide',
    ),
  ];
}

// Kopīgs saraksts, ko lieto pārskats, grafiks un paziņojumi.
// To aizpilda dati no servera.
final List<Subscription> sharedSubscriptions = <Subscription>[];