class Traveller {
  Traveller({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  factory Traveller.fromJson(Map<String, dynamic> json) {
    return Traveller(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
    );
  }
}

class TripSummary {
  TripSummary({
    required this.id,
    required this.title,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.role,
    required this.hasCover,
  });

  final String id;
  final String title;
  final String destination;
  final String startDate;
  final String endDate;
  final String role;
  final bool hasCover;

  factory TripSummary.fromJson(Map<String, dynamic> json) {
    return TripSummary(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      destination: json['destination'] as String? ?? '',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      role: json['role'] as String? ?? '',
      hasCover: json['hasCover'] as bool? ?? false,
    );
  }
}

class Person {
  Person({this.userId = '', required this.name, required this.homeCity, required this.role});

  final String userId;
  final String name;
  final String homeCity;
  final String role;

  factory Person.fromJson(Map<String, dynamic> json) {
    return Person(
      userId: json['userId'] as String? ?? json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      homeCity: json['homeCity'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }
}

class Stop {
  Stop({
    this.id = '',
    required this.day,
    required this.startTime,
    required this.title,
    required this.location,
    required this.details,
    this.participants = const [],
  });

  final String id;
  final String day;
  final String? startTime;
  final String title;
  final String location;
  final String details;
  final List<String> participants;

  factory Stop.fromJson(Map<String, dynamic> json) {
    final time = json['startTime'] as String?;
    return Stop(
      id: json['id'] as String? ?? '',
      day: json['day'] as String? ?? '',
      startTime: time == null || time.isEmpty ? null : time,
      title: json['title'] as String? ?? '',
      location: json['location'] as String? ?? '',
      details: json['details'] as String? ?? '',
      participants: (json['participants'] as List? ?? []).map((item) => item.toString()).toList(),
    );
  }
}

class TripFile {
  TripFile({required this.id, required this.name, this.description = '', this.category = ''});

  final String id;
  final String name;
  final String description;
  final String category;

  factory TripFile.fromJson(Map<String, dynamic> json) {
    return TripFile(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? '',
    );
  }
}

class ExpenseItem {
  ExpenseItem({
    this.id = '',
    required this.title,
    required this.amountCents,
    required this.paidBy,
    this.paidById = '',
    required this.category,
    required this.spentOn,
    this.splitType = 'equal',
    this.shares = const [],
  });

  final String id;
  final String title;
  final int amountCents;
  final String paidBy;
  final String paidById;
  final String category;
  final String spentOn;
  final String splitType;
  final List<String> shares;

  factory ExpenseItem.fromJson(Map<String, dynamic> json) {
    return ExpenseItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      amountCents: asInt(json['amountCents']),
      paidBy: json['paidByName'] as String? ?? json['paidBy'] as String? ?? '',
      paidById: json['paidBy'] as String? ?? '',
      category: json['category'] as String? ?? '',
      spentOn: json['spentOn'] as String? ?? '',
      splitType: json['splitType'] as String? ?? 'equal',
      shares: ((json['shares'] as List? ?? []).whereType<Map>().map((share) => share['userId']?.toString() ?? '')).where((id) => id.isNotEmpty).toList(),
    );
  }
}

class Settlement {
  Settlement({required this.id, required this.fromName, required this.toName, required this.amountCents, required this.fromUser, required this.toUser});

  final String id;
  final String fromName;
  final String toName;
  final int amountCents;
  final String fromUser;
  final String toUser;
}

class Debt {
  Debt({
    required this.fromName,
    required this.toName,
    required this.amountCents,
    this.fromUser = '',
    this.toUser = '',
  });

  final String fromName;
  final String toName;
  final int amountCents;
  final String fromUser;
  final String toUser;
}

class CheckItem {
  CheckItem({required this.id, required this.label, required this.note, required this.tickedBy});

  final String id;
  final String label;
  final String note;
  final List<String> tickedBy;
}

class CheckSection {
  CheckSection({required this.id, required this.title, required this.detail, required this.items});

  final String id;
  final String title;
  final String detail;
  final List<CheckItem> items;
}

class BagItem {
  BagItem({required this.id, required this.label, required this.packed});

  final String id;
  final String label;
  final bool packed;
}

class BagSection {
  BagSection({required this.id, required this.title, required this.items});

  final String id;
  final String title;
  final List<BagItem> items;
}

class Bag {
  Bag({required this.id, required this.name, required this.items, required this.sections});

  final String id;
  final String name;
  final List<BagItem> items;
  final List<BagSection> sections;
}

class TripDetail {
  TripDetail({
    required this.trip,
    required this.people,
    required this.stops,
    required this.tickets,
    required this.documents,
    required this.currency,
    required this.expenses,
    this.me = '',
    this.personalDocuments = const [],
    this.settlements = const [],
    this.debts = const [],
    this.groupChecks = const [],
    this.personalChecks = const [],
    this.luggage = const [],
  });

  final TripSummary trip;
  final String me;
  final List<Person> people;
  final List<Stop> stops;
  final List<TripFile> tickets;
  final List<TripFile> documents;
  final List<TripFile> personalDocuments;
  final String currency;
  final List<ExpenseItem> expenses;
  final List<Settlement> settlements;
  final List<Debt> debts;
  final List<CheckSection> groupChecks;
  final List<CheckSection> personalChecks;
  final List<Bag> luggage;

  factory TripDetail.fromJson(Map<String, dynamic> json) {
    final expenses = json['expenses'] as Map<String, dynamic>? ?? {};
    final checklist = json['checklist'] as Map<String, dynamic>? ?? {};
    return TripDetail(
      trip: TripSummary.fromJson(json['trip'] as Map<String, dynamic>),
      me: json['me'] as String? ?? '',
      people: (json['people'] as List? ?? []).map((item) => Person.fromJson(item as Map<String, dynamic>)).toList(),
      stops: (json['stops'] as List? ?? []).map((item) => Stop.fromJson(item as Map<String, dynamic>)).toList(),
      tickets: (json['tickets'] as List? ?? []).map((item) => TripFile.fromJson(item as Map<String, dynamic>)).toList(),
      documents: (json['documents'] as List? ?? []).map((item) => TripFile.fromJson(item as Map<String, dynamic>)).toList(),
      personalDocuments: (json['personalDocuments'] as List? ?? []).map((item) => TripFile.fromJson(item as Map<String, dynamic>)).toList(),
      currency: expenses['currency'] as String? ?? 'INR',
      expenses: (expenses['items'] as List? ?? []).map((item) => ExpenseItem.fromJson(item as Map<String, dynamic>)).toList(),
      settlements: (expenses['settlements'] as List? ?? []).map((item) {
        final row = item as Map<String, dynamic>;
        return Settlement(
          id: row['id'] as String? ?? '',
          fromUser: row['fromUser'] as String? ?? '',
          toUser: row['toUser'] as String? ?? '',
          fromName: row['fromName'] as String? ?? '',
          toName: row['toName'] as String? ?? '',
          amountCents: asInt(row['amountCents']),
        );
      }).toList(),
      debts: (expenses['debts'] as List? ?? []).map((item) {
        final row = item as Map<String, dynamic>;
        return Debt(
          fromName: row['fromName'] as String? ?? '',
          toName: row['toName'] as String? ?? '',
          amountCents: asInt(row['amountCents']),
          fromUser: row['fromUser'] as String? ?? '',
          toUser: row['toUser'] as String? ?? '',
        );
      }).toList(),
      groupChecks: _sections(checklist['group']),
      personalChecks: _sections(checklist['personal']),
      luggage: (json['luggage'] as List? ?? []).map((item) {
        final bag = item as Map<String, dynamic>;
        return Bag(
          id: bag['id'] as String? ?? '',
          name: bag['name'] as String? ?? '',
          items: _bagItems(bag['items']),
          sections: (bag['sections'] as List? ?? []).map((section) {
            final row = section as Map<String, dynamic>;
            return BagSection(id: row['id'] as String? ?? '', title: row['title'] as String? ?? '', items: _bagItems(row['items']));
          }).toList(),
        );
      }).toList(),
    );
  }
}

List<CheckSection> _sections(dynamic side) {
  final map = side is Map<String, dynamic> ? side : <String, dynamic>{};
  return (map['sections'] as List? ?? []).map((item) {
    final section = item as Map<String, dynamic>;
    return CheckSection(
      id: section['id'] as String? ?? '',
      title: section['title'] as String? ?? '',
      detail: section['detail'] as String? ?? '',
      items: (section['items'] as List? ?? []).map((entry) {
        final row = entry as Map<String, dynamic>;
        return CheckItem(
          id: row['id'] as String? ?? '',
          label: row['label'] as String? ?? '',
          note: row['note'] as String? ?? '',
          tickedBy: (row['tickedBy'] as List? ?? []).map((id) => id.toString()).toList(),
        );
      }).toList(),
    );
  }).toList();
}

List<BagItem> _bagItems(dynamic value) {
  return (value as List? ?? []).map((item) {
    final row = item as Map<String, dynamic>;
    return BagItem(id: row['id'] as String? ?? '', label: row['label'] as String? ?? '', packed: row['packed'] as bool? ?? false);
  }).toList();
}

int asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('$value') ?? 0;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatDay(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (month == null || day == null || month < 1 || month > 12) return iso;
  return '$day ${_months[month - 1]} ${parts[0]}';
}

String formatChipDay(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (month == null || day == null || month < 1 || month > 12) return iso;
  return '$day ${_months[month - 1]}';
}

String formatSpan(String start, String end) {
  if (start.length >= 4 && start.substring(0, 4) == end.substring(0, 4)) {
    return '${formatChipDay(start)} – ${formatDay(end)}';
  }
  return '${formatDay(start)} – ${formatDay(end)}';
}

String formatMoney(int cents, String currency) {
  final amount = cents / 100;
  final text = amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
  return '$currency $text';
}

int nightsBetween(String start, String end) {
  final from = DateTime.tryParse(start);
  final to = DateTime.tryParse(end);
  if (from == null || to == null) return 0;
  final nights = to.difference(from).inDays;
  return nights < 0 ? 0 : nights;
}
