// Pieejamās kategorijas
const List<String> subscriptionCategories = [
  'Izklaide',
  'Veselība',
  'Mākonis',
  'Cits',
];

// Cik dienas pirms norakstīšanas var atgādināt
const List<int> remindOptions = [1, 3, 7, 14];

// Viens abonements
class Subscription {
  final int? id;
  final String name;
  final double amount;
  final DateTime nextPayment;
  final bool rarelyUsed;
  final String category;
  final int remindDaysBefore;

  const Subscription({
    this.id,
    required this.name,
    required this.amount,
    required this.nextPayment,
    this.rarelyUsed = false,
    this.category = 'Cits',
    this.remindDaysBefore = 3,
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
      remindDaysBefore: (json['remind_days_before'] as num?)?.toInt() ?? 3,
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
      'remind_days_before': remindDaysBefore,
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
    int? remindDaysBefore,
  }) {
    return Subscription(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      nextPayment: nextPayment ?? this.nextPayment,
      rarelyUsed: rarelyUsed ?? this.rarelyUsed,
      category: category ?? this.category,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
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

  // Atgādinājuma teksts: "pirms 1 dienas" / "pirms 3 dienām"
  String get remindText => remindDaysBefore == 1
      ? 'pirms 1 dienas'
      : 'pirms $remindDaysBefore dienām';
}

// Kopīgs saraksts, ko lieto pārskats, grafiks un paziņojumi.
// To aizpilda dati no servera.
final List<Subscription> sharedSubscriptions = <Subscription>[];