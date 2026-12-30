import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../format.dart';
import '../models/models.dart';
import 'session_provider.dart';

/// Which ledger is on screen: the user's own or their family's.
enum Book { personal, family }

final _userId =
    Provider((ref) => ref.watch(sessionProvider.select((s) => s.user?.id)));

final _chosenBook = NotifierProvider<_ChosenBook, Book>(_ChosenBook.new);

/// Remembers the last book per account, so a shared expense is not recorded in
/// the personal book after every restart.
class _ChosenBook extends Notifier<Book> {
  String? _key;
  bool _picked = false;

  @override
  Book build() {
    final id = ref.watch(_userId);
    final key = _key = id == null ? null : 'book_$id';
    _picked = false;
    if (key != null) {
      ref.read(storeProvider).read(key).then((saved) {
        if (key == _key && !_picked && saved == Book.family.name) {
          state = Book.family;
        }
      });
    }
    return Book.personal;
  }

  void choose(Book book) {
    _picked = true;
    state = book;
    final key = _key;
    if (key != null) ref.read(storeProvider).write(key, book.name).ignore();
  }
}

/// Falls back to personal as soon as the user is no longer in a family.
final bookProvider = Provider<Book>((ref) {
  final inFamily =
      ref.watch(sessionProvider.select((s) => s.user?.familyId != null));
  return inFamily ? ref.watch(_chosenBook) : Book.personal;
});

void chooseBook(WidgetRef ref, Book book) =>
    ref.read(_chosenBook.notifier).choose(book);

final selectedDateProvider =
    StateProvider<DateTime>((ref) => dateOnly(DateTime.now()));

final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

/// Bumped after any change so that everything on screen is fetched again.
final dataVersionProvider = StateProvider<int>((ref) => 0);

void refreshData(WidgetRef ref) {
  ref.read(dataVersionProvider.notifier).state++;
  // Membership can change elsewhere, for example when the head removes someone.
  ref.read(sessionProvider.notifier).refreshUser().ignore();
}

/// Shared dependencies of every fetch: who is asking, which book, and freshness.
String _scope(Ref ref) {
  ref.watch(_userId);
  ref.watch(dataVersionProvider);
  return ref.watch(bookProvider).name;
}

final summaryProvider = FutureProvider.autoDispose<Summary>((ref) {
  final date = ref.watch(selectedDateProvider);
  return ref.watch(apiProvider).summary(_scope(ref), apiDate(date));
});

/// Carries its month, because the previous one stays on screen while the next loads.
final monthTransactionsProvider =
    FutureProvider.autoDispose<({DateTime month, List<Txn> list})>((ref) async {
  final month = ref.watch(selectedMonthProvider);
  final last = DateTime(month.year, month.month + 1, 0);
  final list = await ref
      .watch(apiProvider)
      .transactions(_scope(ref), apiDate(month), apiDate(last));
  return (month: month, list: list);
});

final rangeTransactionsProvider = FutureProvider.autoDispose
    .family<List<Txn>, ({DateTime from, DateTime to})>((ref, range) => ref
        .watch(apiProvider)
        .transactions(_scope(ref), apiDate(range.from), apiDate(range.to)));

final categoriesProvider = FutureProvider.autoDispose<List<Category>>(
    (ref) => ref.watch(apiProvider).categories(_scope(ref)));

final assetsProvider = FutureProvider.autoDispose<List<Asset>>(
    (ref) => ref.watch(apiProvider).assets(_scope(ref)));

/// Ordered by due date.
final billsProvider = FutureProvider.autoDispose<List<Bill>>(
    (ref) => ref.watch(apiProvider).bills(_scope(ref)));

/// Where the wallet used last is remembered, per account and book.
String lastWalletKey(WidgetRef ref) =>
    'wallet_${ref.read(bookProvider).name}_${ref.read(_userId)}';

final familyProvider = FutureProvider.autoDispose<FamilyGroup?>((ref) {
  _scope(ref);
  return ref.watch(apiProvider).family();
});

/// The photo of one transaction. The key changes with the photo, so a replaced one is refetched.
final receiptProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String id, String key})>((ref, photo) =>
        ref.watch(apiProvider).receipt(ref.watch(bookProvider).name, photo.id));
