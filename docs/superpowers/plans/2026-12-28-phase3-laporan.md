# Phase 3: Tab Laporan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement daily & monthly reports with totals, category breakdown, statistics, and bar chart per PRD 3.4; replace ComingSoonScreen placeholder in home_screen.

**Architecture:** ReportRepository queries DB for transaction totals (daily/monthly, per category, by type). ReportProvider manages state. UI screens display data via ReportScreen tabs (harian/bulanan/grafik). Bar chart uses fl_chart library.

**Tech Stack:** Flutter, sqflite (existing DB), Provider, fl_chart (existing dependency)

**Spec:** `kasir_app/PRD_Kasir_Pemasukan_Pengeluaran.md` section 3.4

## Global Constraints

- Laporan harian: pilih tanggal, tampilkan pemasukan/pengeluaran/selisih per kategori + list transaksi
- Laporan bulanan: pilih bulan, tampilkan pemasukan/pengeluaran/selisih + statistik (rata-rata/hari, top kategori)
- Grafik bulanan: bar chart X=1-31, Y=pemasukan/pengeluaran/selisih per hari, toggle, tooltip
- Database: transaksi ada field `type` (income/expense), `category_id`, `date` (YYYY-MM-DD), `amount`
- Units: semua amount integer Rp
- No breaking changes to existing features (Kasir, Transaksi, Produk, Backup)

## Review Focus

1. **Daily total zero when no transactions** — query returns empty list, totals must be 0 not null
2. **Category breakdown accuracy** — multiple txns same category must sum correctly
3. **Selisih calculation** — pemasukan - pengeluaran, sign matters (can be negative)
4. **Date filtering** — YYYY-MM-DD parsing, timezone edge cases (avoid DateTime.now() without explicit tz context)
5. **Chart rendering under load** — 31 bars with real data, no lag or memory leak

---

## Task 1: ReportRepository — Query Methods

**Files:**
- Create: `lib/data/repositories/report_repository.dart`
- Test: `test/report_repository_test.dart`

**Interfaces:**
- Consumes: DatabaseHelper (existing instance), DbConstants (existing), TransactionModel
- Produces:
  - `Future<Map<String, int>> getDailyTotalsByType(String date)` → `{type: amount}` (e.g., `{'income': 50000, 'expense': 10000}`)
  - `Future<Map<String, Map<String, int>>> getDailyByCategory(String date)` → `{type: {categoryName: amount}}`
  - `Future<Map<String, int>> getMonthlyTotalsByType(int year, int month)` → `{type: amount}`
  - `Future<Map<String, Map<String, int>>> getMonthlyByCategory(int year, int month)` → `{type: {categoryName: amount}}`
  - `Future<Map<int, Map<String, int>>> getMonthlyDailyBreakdown(int year, int month)` → `{day: {type: amount}}` for chart

- [ ] **Step 1: Write failing test for getDailyTotalsByType with zero transactions**

```dart
test('getDailyTotalsByType returns {income: 0, expense: 0} when no transactions', () async {
  final result = await repo.getDailyTotalsByType('2026-12-28');
  expect(result, {'income': 0, 'expense': 0});
});
```

- [ ] **Step 2: Run test, verify fails**

Run: `flutter test test/report_repository_test.dart -v`
Expected: FAIL (method not found)

- [ ] **Step 3: Implement getDailyTotalsByType in report_repository.dart**

Query transactions WHERE date = `date` AND type IN ('income', 'expense'), sum amount per type. Return `{'income': 0, 'expense': 0}` as defaults, overwrite with actual sums.

- [ ] **Step 4: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart::getDailyTotalsByType -v`
Expected: PASS

- [ ] **Step 5: Write failing test for getDailyTotalsByType with mixed transactions**

```dart
test('getDailyTotalsByType sums income and expense separately', () async {
  // Insert 2 income txns (30k + 20k), 1 expense (5k), all date 2026-12-28
  await insertTestTransactions([
    (type: 'income', amount: 30000, date: '2026-12-28'),
    (type: 'income', amount: 20000, date: '2026-12-28'),
    (type: 'expense', amount: 5000, date: '2026-12-28'),
  ]);
  
  final result = await repo.getDailyTotalsByType('2026-12-28');
  expect(result['income'], 50000);
  expect(result['expense'], 5000);
});
```

- [ ] **Step 6: Run test, verify fails**

Expected: FAIL (sums don't match, test helper missing, or no data)

- [ ] **Step 7: Implement test helper insertTestTransactions, update getDailyTotalsByType if needed**

Helper sets up DB with real transactions for testing. Update method to handle multiple rows per type.

- [ ] **Step 8: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart -v`
Expected: PASS for both daily tests

- [ ] **Step 9: Write failing test for getDailyByCategory**

```dart
test('getDailyByCategory groups by category within type', () async {
  // Insert: income Penjualan 30k, income Lainnya 10k, expense Bahan 5k
  await insertTestTransactions([
    (type: 'income', categoryName: 'Penjualan', amount: 30000, date: '2026-12-28'),
    (type: 'income', categoryName: 'Lainnya', amount: 10000, date: '2026-12-28'),
    (type: 'expense', categoryName: 'Bahan Baku', amount: 5000, date: '2026-12-28'),
  ]);
  
  final result = await repo.getDailyByCategory('2026-12-28');
  expect(result['income']['Penjualan'], 30000);
  expect(result['income']['Lainnya'], 10000);
  expect(result['expense']['Bahan Baku'], 5000);
});
```

- [ ] **Step 10: Run test, verify fails**

Expected: FAIL

- [ ] **Step 11: Implement getDailyByCategory**

Query with LEFT JOIN categories, group by type + category_id, sum amount. Return map of maps.

- [ ] **Step 12: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart -v`
Expected: PASS for daily category test

- [ ] **Step 13: Write failing test for getMonthlyTotalsByType**

```dart
test('getMonthlyTotalsByType sums across month, ignores other months', () async {
  await insertTestTransactions([
    (type: 'income', amount: 20000, date: '2026-12-01'),
    (type: 'income', amount: 15000, date: '2026-12-15'),
    (type: 'income', amount: 10000, date: '2026-11-30'), // different month
    (type: 'expense', amount: 3000, date: '2026-12-20'),
  ]);
  
  final result = await repo.getMonthlyTotalsByType(2026, 12);
  expect(result['income'], 35000); // 20k + 15k, NOT 10k
  expect(result['expense'], 3000);
});
```

- [ ] **Step 14: Run test, verify fails**

Expected: FAIL

- [ ] **Step 15: Implement getMonthlyTotalsByType**

Query WHERE date BETWEEN 2026-12-01 AND 2026-12-31. Sum by type.

- [ ] **Step 16: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart -v`
Expected: PASS for monthly test

- [ ] **Step 17: Write failing test for getMonthlyByCategory**

```dart
test('getMonthlyByCategory groups by category and type for month', () async {
  await insertTestTransactions([
    (type: 'income', categoryName: 'Penjualan', amount: 30000, date: '2026-12-05'),
    (type: 'income', categoryName: 'Penjualan', amount: 15000, date: '2026-12-20'),
    (type: 'income', categoryName: 'Lainnya', amount: 5000, date: '2026-12-10'),
    (type: 'expense', categoryName: 'Bahan Baku', amount: 10000, date: '2026-12-08'),
  ]);
  
  final result = await repo.getMonthlyByCategory(2026, 12);
  expect(result['income']['Penjualan'], 45000); // 30k + 15k
  expect(result['income']['Lainnya'], 5000);
  expect(result['expense']['Bahan Baku'], 10000);
});
```

- [ ] **Step 18: Run test, verify fails**

Expected: FAIL

- [ ] **Step 19: Implement getMonthlyByCategory**

Similar to getDailyByCategory but filter by month range.

- [ ] **Step 20: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart -v`
Expected: PASS

- [ ] **Step 21: Write failing test for getMonthlyDailyBreakdown (chart data)**

```dart
test('getMonthlyDailyBreakdown returns daily totals keyed by day 1-31', () async {
  await insertTestTransactions([
    (type: 'income', amount: 20000, date: '2026-12-01'),
    (type: 'expense', amount: 5000, date: '2026-12-01'),
    (type: 'income', amount: 15000, date: '2026-12-02'),
    (type: 'expense', amount: 2000, date: '2026-12-15'),
  ]);
  
  final result = await repo.getMonthlyDailyBreakdown(2026, 12);
  expect(result[1]['income'], 20000);
  expect(result[1]['expense'], 5000);
  expect(result[2]['income'], 15000);
  expect(result[2]['expense'], 0); // Not present, so 0
  expect(result[15]['income'], 0);
  expect(result[15]['expense'], 2000);
});
```

- [ ] **Step 22: Run test, verify fails**

Expected: FAIL

- [ ] **Step 23: Implement getMonthlyDailyBreakdown**

Query month, extract day from date, group by day + type, return map keyed by day (1-31) with income/expense sums. Fill missing days with 0.

- [ ] **Step 24: Run test, verify passes**

Run: `flutter test test/report_repository_test.dart -v`
Expected: PASS for all 5 methods

- [ ] **Step 25: Commit**

```bash
git add lib/data/repositories/report_repository.dart test/report_repository_test.dart
git commit -m "add report repository with daily/monthly query methods"
```

---

## Task 2: ReportProvider — State Management

**Files:**
- Create: `lib/providers/report_provider.dart`
- Test: `test/report_provider_test.dart`

**Interfaces:**
- Consumes: ReportRepository, DateTime (Dart stdlib)
- Produces:
  - Properties:
    - `DateTime selectedDate` (harian)
    - `int selectedYear`, `int selectedMonth` (bulanan)
    - `Map<String, int> dailyTotals` (income/expense)
    - `Map<String, Map<String, int>> dailyByCategory`
    - `Map<String, int> monthlyTotals`
    - `Map<String, Map<String, int>> monthlyByCategory`
    - `Map<int, Map<String, int>> monthlyDailyBreakdown` (chart)
    - `String? errorMessage`
  - Methods:
    - `void setSelectedDate(DateTime date)` → fetch daily data
    - `void setSelectedMonth(int year, int month)` → fetch monthly data
    - `int getDailyDifference()` → income - expense
    - `int getMonthlyDifference()` → income - expense
    - `double getMonthlyAvgDailyIncome()` → monthly income / days with data
    - `MapEntry<String, int>? getTopIncomeCategory()` → category with max income
    - `MapEntry<String, int>? getTopExpenseCategory()` → category with max expense

- [ ] **Step 1: Write failing test for getDailyDifference**

```dart
test('getDailyDifference returns income - expense', () async {
  provider.dailyTotals = {'income': 50000, 'expense': 10000};
  expect(provider.getDailyDifference(), 40000);
});

test('getDailyDifference can be negative', () async {
  provider.dailyTotals = {'income': 10000, 'expense': 50000};
  expect(provider.getDailyDifference(), -40000);
});

test('getDailyDifference returns 0 when empty', () async {
  provider.dailyTotals = {'income': 0, 'expense': 0};
  expect(provider.getDailyDifference(), 0);
});
```

- [ ] **Step 2: Run test, verify all fail**

Expected: FAIL (provider not found or method not found)

- [ ] **Step 3: Implement ReportProvider with getDailyDifference, getMonthlyDifference**

```dart
class ReportProvider extends ChangeNotifier {
  final ReportRepository _repo;
  
  DateTime selectedDate = DateTime.now();
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;
  
  Map<String, int> dailyTotals = {'income': 0, 'expense': 0};
  Map<String, Map<String, int>> dailyByCategory = {};
  Map<String, int> monthlyTotals = {'income': 0, 'expense': 0};
  Map<String, Map<String, int>> monthlyByCategory = {};
  Map<int, Map<String, int>> monthlyDailyBreakdown = {};
  String? errorMessage;
  
  int getDailyDifference() => (dailyTotals['income'] ?? 0) - (dailyTotals['expense'] ?? 0);
  int getMonthlyDifference() => (monthlyTotals['income'] ?? 0) - (monthlyTotals['expense'] ?? 0);
}
```

- [ ] **Step 4: Run test, verify passes**

Run: `flutter test test/report_provider_test.dart -v`
Expected: PASS for difference tests

- [ ] **Step 5: Write failing test for getMonthlyAvgDailyIncome**

```dart
test('getMonthlyAvgDailyIncome calculates avg income across days with transactions', () async {
  provider.monthlyDailyBreakdown = {
    1: {'income': 20000, 'expense': 5000},
    5: {'income': 30000, 'expense': 0},
    10: {'income': 0, 'expense': 10000},
  };
  // 3 days, total income 50k = 50000 / 3 ≈ 16666
  expect(provider.getMonthlyAvgDailyIncome(), closeTo(16666.67, 1));
});
```

- [ ] **Step 6: Run test, verify fails**

Expected: FAIL

- [ ] **Step 7: Implement getMonthlyAvgDailyIncome**

Sum all income values in monthlyDailyBreakdown, divide by number of days with any transaction.

- [ ] **Step 8: Run test, verify passes**

Run: `flutter test test/report_provider_test.dart -v`
Expected: PASS

- [ ] **Step 9: Write failing test for getTopIncomeCategory, getTopExpenseCategory**

```dart
test('getTopIncomeCategory returns category with highest income', () async {
  provider.monthlyByCategory = {
    'income': {
      'Penjualan': 100000,
      'Lainnya': 20000,
    },
    'expense': {
      'Bahan Baku': 50000,
    },
  };
  final top = provider.getTopIncomeCategory();
  expect(top?.key, 'Penjualan');
  expect(top?.value, 100000);
});

test('getTopExpenseCategory returns category with highest expense', () async {
  provider.monthlyByCategory = {
    'income': {'Penjualan': 100000},
    'expense': {
      'Bahan Baku': 50000,
      'Gaji': 80000,
    },
  };
  final top = provider.getTopExpenseCategory();
  expect(top?.key, 'Gaji');
  expect(top?.value, 80000);
});

test('getTopIncomeCategory returns null when no income', () async {
  provider.monthlyByCategory = {'income': {}, 'expense': {}};
  expect(provider.getTopIncomeCategory(), isNull);
});
```

- [ ] **Step 10: Run test, verify fails**

Expected: FAIL

- [ ] **Step 11: Implement getTopIncomeCategory, getTopExpenseCategory**

Filter monthlyByCategory by type, find max value category, return as MapEntry.

- [ ] **Step 12: Run test, verify passes**

Run: `flutter test test/report_provider_test.dart -v`
Expected: PASS

- [ ] **Step 13: Write failing test for setSelectedDate, setSelectedMonth**

```dart
test('setSelectedDate fetches daily data and notifies', () async {
  final date = DateTime(2026, 12, 28);
  await provider.setSelectedDate(date);
  expect(provider.selectedDate, date);
  expect(provider.dailyTotals.isNotEmpty, isTrue);
});

test('setSelectedMonth fetches monthly data and notifies', () async {
  await provider.setSelectedMonth(2026, 12);
  expect(provider.selectedYear, 2026);
  expect(provider.selectedMonth, 12);
  expect(provider.monthlyTotals.isNotEmpty, isTrue);
});
```

- [ ] **Step 14: Run test, verify fails**

Expected: FAIL (methods not found or data not fetched)

- [ ] **Step 15: Implement setSelectedDate, setSelectedMonth with repo calls**

```dart
Future<void> setSelectedDate(DateTime date) async {
  selectedDate = date;
  final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  dailyTotals = await _repo.getDailyTotalsByType(dateStr);
  dailyByCategory = await _repo.getDailyByCategory(dateStr);
  notifyListeners();
}

Future<void> setSelectedMonth(int year, int month) async {
  selectedYear = year;
  selectedMonth = month;
  monthlyTotals = await _repo.getMonthlyTotalsByType(year, month);
  monthlyByCategory = await _repo.getMonthlyByCategory(year, month);
  monthlyDailyBreakdown = await _repo.getMonthlyDailyBreakdown(year, month);
  notifyListeners();
}
```

- [ ] **Step 16: Run test, verify passes**

Run: `flutter test test/report_provider_test.dart -v`
Expected: PASS for all provider tests

- [ ] **Step 17: Commit**

```bash
git add lib/providers/report_provider.dart test/report_provider_test.dart
git commit -m "add report provider with daily/monthly state and calculations"
```

---

## Task 3: ReportScreen — Main Tab Replacement

**Files:**
- Create: `lib/screens/laporan/report_screen.dart`
- Modify: `lib/screens/home_screen.dart` (replace ComingSoonScreen for tab 3)

**Interfaces:**
- Consumes: ReportProvider, DateTime
- Produces: Widget ReportScreen with 3 tabs

- [ ] **Step 1: Create ReportScreen with DefaultTabController**

```dart
class ReportScreen extends StatefulWidget {
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Harian'),
            Tab(text: 'Bulanan'),
            Tab(text: 'Grafik'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          DailyReportScreen(),
          MonthlyReportScreen(),
          MonthlyChartScreen(),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Update home_screen.dart tab index 2 (Laporan) to use ReportScreen**

Replace `ComingSoonScreen(title: 'Laporan')` with `ReportScreen()`.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/laporan/report_screen.dart lib/screens/home_screen.dart
git commit -m "add report screen and replace laporan placeholder"
```

---

## Task 4: DailyReportScreen

**Files:**
- Create: `lib/screens/laporan/daily_report_screen.dart`

**Interfaces:**
- Consumes: ReportProvider
- Produces: Widget with date picker, totals, category breakdown, transaction list

- [ ] **Step 1: Implement DailyReportScreen layout**

- Date picker at top (selectable, default today)
- Summary cards: pemasukan, pengeluaran, selisih
- Category breakdown (2 columns: income / expense)
- Transaction list for selected date

- [ ] **Step 2: Commit**

```bash
git add lib/screens/laporan/daily_report_screen.dart
git commit -m "add daily report screen UI"
```

---

## Task 5: MonthlyReportScreen

**Files:**
- Create: `lib/screens/laporan/monthly_report_screen.dart`

**Interfaces:**
- Consumes: ReportProvider
- Produces: Widget with month picker, totals, statistics, category breakdown

- [ ] **Step 1: Implement MonthlyReportScreen layout**

- Month/Year picker at top
- Summary cards: pemasukan, pengeluaran, selisih, avg daily income
- Statistics: top income category, top expense category
- Category breakdown (2 columns)

- [ ] **Step 2: Commit**

```bash
git add lib/screens/laporan/monthly_report_screen.dart
git commit -m "add monthly report screen UI"
```

---

## Task 6: MonthlyChartScreen — Bar Chart

**Files:**
- Create: `lib/screens/laporan/monthly_chart_screen.dart`

**Interfaces:**
- Consumes: ReportProvider, fl_chart
- Produces: Widget with bar chart + toggles for income/expense/both

- [ ] **Step 1: Implement MonthlyChartScreen with fl_chart BarChart**

- X-axis: days 1-31
- Y-axis: amount (dynamic based on data)
- 3 toggles: show income, show expense, show both
- Tooltip on tap showing day and amount

- [ ] **Step 2: Commit**

```bash
git add lib/screens/laporan/monthly_chart_screen.dart
git commit -m "add monthly chart screen with fl_chart bar chart"
```

---

## Task 7: Register ReportProvider in main.dart

**Files:**
- Modify: `lib/main.dart`

**Interfaces:**
- Consumes: ReportProvider, DatabaseHelper, ReportRepository
- Produces: Provider registration

- [ ] **Step 1: Add ReportProvider to MultiProvider in main()**

```dart
Provider<DatabaseHelper>(create: (_) => DatabaseHelper.instance),
Provider<ReportRepository>(
  create: (_) => ReportRepository(dbHelper: _.read<DatabaseHelper>()),
),
ChangeNotifierProvider<ReportProvider>(
  create: (_) => ReportProvider(
    repo: _.read<ReportRepository>(),
  ),
),
```

- [ ] **Step 2: Commit**

```bash
git add lib/main.dart
git commit -m "register report provider in main"
```

---

## Verification

After all tasks:

- [ ] Run `flutter analyze` — 0 errors
- [ ] Run `flutter test` — all tests pass, including 6 new report tests + existing tests
- [ ] Check ReportScreen renders in app under tab 3 (Laporan)
- [ ] No changes to Kasir, Transaksi, Produk, Backup tabs
