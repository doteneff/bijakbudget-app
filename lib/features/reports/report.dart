import 'package:intl/intl.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';

enum PeriodKind { month, year, custom }

int _days(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day)
    .difference(DateTime.utc(from.year, from.month, from.day))
    .inDays;

DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// The same day in another month, or that month's last day when it is shorter.
DateTime _dayIn(int year, int month, int day) {
  final last = DateTime(year, month + 1, 0);
  return day < last.day ? DateTime(last.year, last.month, day) : last;
}

/// An inclusive range of dates.
class ReportPeriod {
  final PeriodKind kind;
  final DateTime from, to;

  ReportPeriod.month(DateTime d)
      : kind = PeriodKind.month,
        from = DateTime(d.year, d.month),
        to = DateTime(d.year, d.month + 1, 0);

  ReportPeriod.year(int year)
      : kind = PeriodKind.year,
        from = DateTime(year),
        to = DateTime(year, 12, 31);

  ReportPeriod.custom(DateTime from, DateTime to)
      : kind = PeriodKind.custom,
        from = dateOnly(from),
        to = dateOnly(to);

  int get days => _days(from, to) + 1;

  ReportPeriod shift(int by) => switch (kind) {
        PeriodKind.month =>
          ReportPeriod.month(DateTime(from.year, from.month + by)),
        PeriodKind.year => ReportPeriod.year(from.year + by),
        PeriodKind.custom => ReportPeriod.custom(
            _addDays(from, by * days), _addDays(to, by * days)),
      };

  bool contains(DateTime d) => !d.isBefore(from) && !d.isAfter(to);

  String get label => switch (kind) {
        PeriodKind.month => monthName(from),
        PeriodKind.year => '${from.year}',
        PeriodKind.custom => dateRange(from, to),
      };
}

String dateRange(DateTime from, DateTime to) {
  final full = DateFormat('d MMM yyyy', 'id_ID');
  return from.year == to.year
      ? '${shortDate(from)} – ${full.format(to)}'
      : '${full.format(from)} – ${full.format(to)}';
}

class Bucket {
  final String label;
  final DateTime from, to;
  double income = 0, expense = 0;

  Bucket(this.label, this.from, this.to);
}

class CategoryTotal {
  final String name;
  final String? icon;
  double amount = 0;

  CategoryTotal(this.name, this.icon);
}

/// Everything shown on the report screen and in its exports.
class Report {
  final ReportPeriod period;
  final List<Txn> transactions;
  final List<Bucket> buckets;
  final List<CategoryTotal> expenses, incomes;
  final double income, expense;

  /// Spending change against the previous period, or null when it had none.
  /// A period still in progress is compared up to the same point in the last one.
  final double? expenseChange;
  final String comparedTo;

  const Report._(
      {required this.period,
      required this.transactions,
      required this.buckets,
      required this.expenses,
      required this.incomes,
      required this.income,
      required this.expense,
      required this.expenseChange,
      required this.comparedTo});

  double get net => income - expense;

  /// [all] must cover the period and the one before it.
  factory Report.of(ReportPeriod period, List<Txn> all, DateTime today) {
    final list = all.where((t) => period.contains(t.date)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final buckets = _bucketsFor(period);
    final expenses = <String, CategoryTotal>{};
    final incomes = <String, CategoryTotal>{};
    var income = 0.0, expense = 0.0;
    for (final t in list) {
      final bucket = buckets
          .firstWhere((b) => !t.date.isBefore(b.from) && !t.date.isAfter(b.to));
      final total = (t.isIncome ? incomes : expenses).putIfAbsent(
          t.categoryId,
          () => CategoryTotal(
              t.category?.name ?? 'Tanpa kategori', t.category?.icon));
      total.amount += t.amount;
      if (t.isIncome) {
        income += t.amount;
        bucket.income += t.amount;
      } else {
        expense += t.amount;
        bucket.expense += t.amount;
      }
    }

    final previous = period.shift(-1);
    final cutoff = period.contains(today) ? dateOnly(today) : period.to;
    final previousCutoff = cutoff == period.to
        ? previous.to
        : switch (period.kind) {
            PeriodKind.month =>
              _dayIn(previous.from.year, previous.from.month, cutoff.day),
            PeriodKind.year =>
              _dayIn(previous.from.year, cutoff.month, cutoff.day),
            PeriodKind.custom =>
              _addDays(previous.from, _days(period.from, cutoff)),
          };
    double spent(DateTime from, DateTime to) => all
        .where(
            (t) => !t.isIncome && !t.date.isBefore(from) && !t.date.isAfter(to))
        .fold(0.0, (sum, t) => sum + t.amount);
    final before = spent(previous.from, previousCutoff);

    List<CategoryTotal> ranked(Map<String, CategoryTotal> m) =>
        m.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));

    return Report._(
      period: period,
      transactions: list,
      buckets: buckets,
      expenses: ranked(expenses),
      incomes: ranked(incomes),
      income: income,
      expense: expense,
      expenseChange:
          before == 0 ? null : (spent(period.from, cutoff) - before) / before,
      comparedTo: dateRange(previous.from, previousCutoff),
    );
  }
}

/// Weeks for short periods, months for longer ones, years beyond two years.
List<Bucket> _bucketsFor(ReportPeriod p) {
  final result = <Bucket>[];
  final months = (p.to.year - p.from.year) * 12 + p.to.month - p.from.month + 1;
  var start = p.from;
  while (!start.isAfter(p.to)) {
    final DateTime natural;
    if (p.kind != PeriodKind.year && p.days <= 62) {
      natural = _addDays(start, 6);
    } else if (months <= 24) {
      natural = DateTime(start.year, start.month + 1, 0);
    } else {
      natural = DateTime(start.year, 12, 31);
    }
    final end = natural.isAfter(p.to) ? p.to : natural;
    final String label;
    if (p.kind == PeriodKind.month) {
      label = start == end ? '${start.day}' : '${start.day}–${end.day}';
    } else if (p.kind != PeriodKind.year && p.days <= 62) {
      label = shortDate(start);
    } else if (months <= 24) {
      label =
          DateFormat(months <= 12 ? 'MMM' : 'MMM yy', 'id_ID').format(start);
    } else {
      label = '${start.year}';
    }
    result.add(Bucket(label, start, end));
    start = _addDays(end, 1);
  }
  return result;
}
