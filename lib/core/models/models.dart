import '../format.dart';

typedef Json = Map<String, dynamic>;

double _money(dynamic v) => (v as num?)?.toDouble() ?? 0;
double? _optionalMoney(dynamic v) => (v as num?)?.toDouble();

class AppUser {
  final String id, name, email, provider, role;
  final String? username, phone, avatarUrl, familyId;
  final bool totpEnabled, hasPassword;

  AppUser.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String? ?? '',
        email = j['email'] as String? ?? '',
        provider = j['provider'] as String? ?? 'local',
        role = j['role'] as String? ?? 'member',
        username = j['username'] as String?,
        phone = j['phone'] as String?,
        avatarUrl = j['avatarUrl'] as String?,
        familyId = j['familyId'] as String?,
        totpEnabled = j['totpEnabled'] as bool? ?? false,
        hasPassword = j['hasPassword'] as bool? ?? false;
}

class Member {
  final String id, name, role;
  final String? avatarUrl;

  Member.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String? ?? '',
        role = j['role'] as String? ?? 'member',
        avatarUrl = j['avatarUrl'] as String?;
}

class FamilyGroup {
  final String id, name, inviteCode;
  final List<Member> members;

  FamilyGroup.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        inviteCode = j['inviteCode'] as String,
        members = (j['members'] as List? ?? [])
            .map((m) => Member.fromJson(m as Json))
            .toList();
}

class Category {
  final String id, name, icon;
  final double monthlyLimit;
  final bool isIncome;

  Category.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        icon = j['icon'] as String? ?? 'other',
        monthlyLimit = _money(j['monthlyLimit']),
        isIncome = j['isIncome'] as bool? ?? false;
}

class Txn {
  final String id, title, categoryId, memberId;
  final String? note, memberName;

  /// Changes whenever the photo does, so it also identifies a cached copy.
  final String? receipt;
  final double amount;
  final bool isIncome;
  final DateTime date;
  final Category? category;

  /// The wallet it was paid from or received in, also when that is since deleted.
  final Asset? asset;

  Txn.fromJson(Json j)
      : id = j['id'] as String,
        title = j['title'] as String,
        categoryId = j['categoryId'] as String,
        memberId = j['memberId'] as String,
        note = j['note'] as String?,
        receipt = j['receipt'] as String?,
        memberName = (j['member'] as Json?)?['name'] as String?,
        amount = _money(j['amount']),
        isIncome = j['type'] == 'income',
        date = DateTime.parse(j['date'] as String),
        category = j['category'] == null
            ? null
            : Category.fromJson(j['category'] as Json),
        asset = j['asset'] == null ? null : Asset.fromJson(j['asset'] as Json);
}

const billFrequencies = {
  'weekly': 'Mingguan',
  'monthly': 'Bulanan',
  'yearly': 'Tahunan',
};

class Bill {
  final String id, name, categoryId, frequency;
  final String? assetId;
  final double amount;
  final DateTime nextDue;

  /// The due date after [nextDue], or null when that one is the last installment.
  final DateTime? followingDue;
  final int? paymentsLeft;
  final Category? category;

  Bill.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        categoryId = j['categoryId'] as String,
        frequency = j['frequency'] as String,
        assetId = j['assetId'] as String?,
        amount = _money(j['amount']),
        nextDue = DateTime.parse(j['nextDue'] as String),
        followingDue = j['followingDue'] == null
            ? null
            : DateTime.parse(j['followingDue'] as String),
        paymentsLeft = (j['paymentsLeft'] as num?)?.toInt(),
        category = j['category'] == null
            ? null
            : Category.fromJson(j['category'] as Json);

  /// Negative when overdue.
  int daysUntilDue(DateTime today) =>
      DateTime.utc(nextDue.year, nextDue.month, nextDue.day)
          .difference(DateTime.utc(today.year, today.month, today.day))
          .inDays;

  /// Everything to pay up to and including [end], overdue payments included.
  double dueBy(DateTime end) {
    final due = DateTime(nextDue.year, nextDue.month, nextDue.day);
    if (due.isAfter(end)) return 0;
    var months = (end.year - due.year) * 12 + end.month - due.month;
    if (end.day < due.day) months--;
    final times = switch (frequency) {
      'weekly' => -daysUntilDue(end) ~/ 7 + 1,
      'yearly' => months ~/ 12 + 1,
      _ => months + 1,
    };
    final left = paymentsLeft;
    return amount * (left != null && left < times ? left : times);
  }
}

class CategorySpending {
  final String categoryId;
  final double spent;

  CategorySpending.fromJson(Json j)
      : categoryId = j['categoryId'] as String,
        spent = _money(j['spent']);
}

class Summary {
  final DateTime date;
  final double? budget, leftAtDate, monthLeft;

  /// The month the budget was entered for. An earlier one was carried over.
  final String? budgetMonth;
  final double daySpent, dayIncome, spentToDate, monthSpent, monthIncome;
  final List<CategorySpending> categories;
  final List<Txn> transactions;

  Summary.fromJson(Json j)
      : date = DateTime.parse(j['date'] as String),
        budget = _optionalMoney(j['budget']),
        budgetMonth = j['budgetMonth'] as String?,
        leftAtDate = _optionalMoney(j['leftAtDate']),
        monthLeft = _optionalMoney(j['monthLeft']),
        daySpent = _money(j['daySpent']),
        dayIncome = _money(j['dayIncome']),
        spentToDate = _money(j['spentToDate']),
        monthSpent = _money(j['monthSpent']),
        monthIncome = _money(j['monthIncome']),
        categories = (j['categories'] as List? ?? [])
            .map((c) => CategorySpending.fromJson(c as Json))
            .toList(),
        transactions = (j['transactions'] as List? ?? [])
            .map((t) => Txn.fromJson(t as Json))
            .toList();

  String get month => apiMonth(date);

  DateTime? get carriedFrom => budgetMonth == null || budgetMonth == month
      ? null
      : DateTime.parse('$budgetMonth-01');
}

const assetTypes = {
  'cash': 'Tunai',
  'bank': 'Rekening bank',
  'ewallet': 'Dompet digital',
  'investment': 'Investasi',
  'property': 'Properti',
  'vehicle': 'Kendaraan',
  'other': 'Lainnya',
};

/// The assets money is paid from. Their balance follows the transactions.
const walletTypes = {'cash', 'bank', 'ewallet'};

class Asset {
  final String id, name, type;
  final String? note;
  final double value;

  Asset.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String,
        type = j['type'] as String,
        note = j['note'] as String?,
        value = _money(j['value']);
}
