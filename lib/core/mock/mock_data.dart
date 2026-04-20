import 'package:flutter/material.dart';
import '../models/app_transaction.dart';
import '../models/budget_category.dart';
import '../models/family_member.dart';

class MockData {
  MockData._();

  static const String currentUserId = 'user_001';
  static const String familyName = 'Keluarga Pratama';
  static const String familyCode = 'PRTRM-7X2K';

  static const List<FamilyMember> familyMembers = [
    FamilyMember(
      id: 'user_001',
      name: 'Andi Pratama',
      email: 'andi.pratama@gmail.com',
      role: 'head',
      avatarColor: 0xFF4F8EF7,
    ),
    FamilyMember(
      id: 'user_002',
      name: 'Sari Pratama',
      email: 'sari.pratama@gmail.com',
      role: 'member',
      avatarColor: 0xFFEC4899,
    ),
  ];

  static final List<BudgetCategory> budgetCategories = [
    const BudgetCategory(id: 'cat_salary', name: 'Gaji', icon: Icons.account_balance_wallet_rounded, color: Color(0xFF22C55E), monthlyLimit: 0, isIncome: true),
    const BudgetCategory(id: 'cat_freelance', name: 'Freelance', icon: Icons.laptop_mac_rounded, color: Color(0xFF06B6D4), monthlyLimit: 0, isIncome: true),
    const BudgetCategory(id: 'cat_investment', name: 'Investasi', icon: Icons.trending_up_rounded, color: Color(0xFF8B5CF6), monthlyLimit: 0, isIncome: true),
    const BudgetCategory(id: 'cat_other_income', name: 'Lain-lain', icon: Icons.add_circle_outline_rounded, color: Color(0xFF94A3B8), monthlyLimit: 0, isIncome: true),
    const BudgetCategory(id: 'cat_food', name: 'Makanan', icon: Icons.restaurant_rounded, color: Color(0xFFF59E0B), monthlyLimit: 3000000),
    const BudgetCategory(id: 'cat_transport', name: 'Transport', icon: Icons.directions_car_rounded, color: Color(0xFF3B82F6), monthlyLimit: 1500000),
    const BudgetCategory(id: 'cat_bills', name: 'Tagihan', icon: Icons.receipt_long_rounded, color: Color(0xFFEF4444), monthlyLimit: 2000000),
    const BudgetCategory(id: 'cat_entertainment', name: 'Hiburan', icon: Icons.movie_rounded, color: Color(0xFFEC4899), monthlyLimit: 800000),
    const BudgetCategory(id: 'cat_health', name: 'Kesehatan', icon: Icons.local_hospital_rounded, color: Color(0xFF10B981), monthlyLimit: 1000000),
    const BudgetCategory(id: 'cat_shopping', name: 'Belanja', icon: Icons.shopping_bag_rounded, color: Color(0xFFF97316), monthlyLimit: 2000000),
    const BudgetCategory(id: 'cat_other', name: 'Lainnya', icon: Icons.more_horiz_rounded, color: Color(0xFF94A3B8), monthlyLimit: 1000000),
  ];

  static final List<AppTransaction> transactions = [
    // ─── April 2026 — Income ─────────────────────────────────────────────
    AppTransaction(id: 'txn_001', title: 'Gaji Bulanan', amount: 12500000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 4, 1), note: 'Gaji PT. Maju Bersama', memberId: 'user_001'),
    AppTransaction(id: 'txn_002', title: 'Gaji Bulanan', amount: 8000000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 4, 1), note: 'Gaji RS Sehat Bersama', memberId: 'user_002'),
    AppTransaction(id: 'txn_003', title: 'Freelance Website', amount: 3500000, type: TransactionType.income, categoryId: 'cat_freelance', date: DateTime(2026, 4, 5), note: 'Proyek web client baru', memberId: 'user_001'),
    // ─── April 2026 — Expense ────────────────────────────────────────────
    AppTransaction(id: 'txn_004', title: 'Belanja Bulanan', amount: 2450000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 4, 3), note: 'Giant Supermarket', memberId: 'user_002'),
    AppTransaction(id: 'txn_005', title: 'Grab', amount: 320000, type: TransactionType.expense, categoryId: 'cat_transport', date: DateTime(2026, 4, 4), note: 'Transportasi minggu pertama', memberId: 'user_001'),
    AppTransaction(id: 'txn_006', title: 'GoFood', amount: 185000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 4, 7), note: 'Makan siang kantor', memberId: 'user_001'),
    AppTransaction(id: 'txn_007', title: 'Tagihan PLN', amount: 750000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 4, 8), note: 'Listrik April 2026', memberId: 'user_001'),
    AppTransaction(id: 'txn_008', title: 'Netflix', amount: 186000, type: TransactionType.expense, categoryId: 'cat_entertainment', date: DateTime(2026, 4, 9), note: 'Langganan bulanan', memberId: 'user_001'),
    AppTransaction(id: 'txn_009', title: 'Apotek Kimia Farma', amount: 245000, type: TransactionType.expense, categoryId: 'cat_health', date: DateTime(2026, 4, 10), note: 'Vitamin C + Obat flu', memberId: 'user_002'),
    AppTransaction(id: 'txn_010', title: 'Bensin', amount: 200000, type: TransactionType.expense, categoryId: 'cat_transport', date: DateTime(2026, 4, 11), note: 'Full tank Pertamax', memberId: 'user_001'),
    AppTransaction(id: 'txn_011', title: 'Spotify', amount: 79000, type: TransactionType.expense, categoryId: 'cat_entertainment', date: DateTime(2026, 4, 12), note: 'Spotify Premium Duo', memberId: 'user_001'),
    AppTransaction(id: 'txn_012', title: 'Tagihan PDAM', amount: 150000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 4, 13), note: 'Air PDAM April', memberId: 'user_001'),
    AppTransaction(id: 'txn_013', title: 'Warung Makan Siang', amount: 65000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 4, 13), memberId: 'user_001'),
    // ─── March 2026 — Income ─────────────────────────────────────────────
    AppTransaction(id: 'txn_014', title: 'Gaji Bulanan', amount: 12500000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 3, 1), note: 'Gaji Maret', memberId: 'user_001'),
    AppTransaction(id: 'txn_015', title: 'Gaji Bulanan', amount: 8000000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 3, 1), memberId: 'user_002'),
    AppTransaction(id: 'txn_016', title: 'Dividen Saham', amount: 1200000, type: TransactionType.income, categoryId: 'cat_investment', date: DateTime(2026, 3, 15), note: 'Dividen Q1 2026', memberId: 'user_001'),
    // ─── March 2026 — Expense ────────────────────────────────────────────
    AppTransaction(id: 'txn_017', title: 'Belanja Bulanan', amount: 2800000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 3, 3), note: 'Hypermart Maret', memberId: 'user_002'),
    AppTransaction(id: 'txn_018', title: 'Tagihan Listrik', amount: 820000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 3, 8), memberId: 'user_001'),
    AppTransaction(id: 'txn_019', title: 'Internet IndiHome', amount: 300000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 3, 5), note: 'Paket 100Mbps', memberId: 'user_001'),
    AppTransaction(id: 'txn_020', title: 'GoFood', amount: 250000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 3, 12), memberId: 'user_001'),
    AppTransaction(id: 'txn_021', title: 'Grab', amount: 450000, type: TransactionType.expense, categoryId: 'cat_transport', date: DateTime(2026, 3, 15), memberId: 'user_001'),
    AppTransaction(id: 'txn_022', title: 'Bioskop CGV', amount: 120000, type: TransactionType.expense, categoryId: 'cat_entertainment', date: DateTime(2026, 3, 20), note: 'Nonton bareng keluarga', memberId: 'user_001'),
    AppTransaction(id: 'txn_023', title: 'Apotek', amount: 180000, type: TransactionType.expense, categoryId: 'cat_health', date: DateTime(2026, 3, 22), memberId: 'user_002'),
    AppTransaction(id: 'txn_024', title: 'Belanja Online', amount: 1200000, type: TransactionType.expense, categoryId: 'cat_shopping', date: DateTime(2026, 3, 25), note: 'Tokopedia — baju anak', memberId: 'user_002'),
    // ─── February 2026 — Income ──────────────────────────────────────────
    AppTransaction(id: 'txn_025', title: 'Gaji Bulanan', amount: 12500000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 2, 1), memberId: 'user_001'),
    AppTransaction(id: 'txn_026', title: 'Gaji Bulanan', amount: 8000000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 2, 1), memberId: 'user_002'),
    AppTransaction(id: 'txn_027', title: 'Bonus Tahunan', amount: 5000000, type: TransactionType.income, categoryId: 'cat_salary', date: DateTime(2026, 2, 20), note: 'Bonus kinerja 2025', memberId: 'user_001'),
    // ─── February 2026 — Expense ─────────────────────────────────────────
    AppTransaction(id: 'txn_028', title: 'Belanja Bulanan', amount: 2200000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 2, 4), memberId: 'user_002'),
    AppTransaction(id: 'txn_029', title: 'Tagihan Listrik', amount: 680000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 2, 8), memberId: 'user_001'),
    AppTransaction(id: 'txn_030', title: 'Internet IndiHome', amount: 300000, type: TransactionType.expense, categoryId: 'cat_bills', date: DateTime(2026, 2, 5), memberId: 'user_001'),
    AppTransaction(id: 'txn_031', title: 'Grab', amount: 380000, type: TransactionType.expense, categoryId: 'cat_transport', date: DateTime(2026, 2, 14), memberId: 'user_001'),
    AppTransaction(id: 'txn_032', title: 'Makan Malam Valentine', amount: 450000, type: TransactionType.expense, categoryId: 'cat_food', date: DateTime(2026, 2, 14), note: 'Dinner romantis 😍', memberId: 'user_001'),
    AppTransaction(id: 'txn_033', title: 'Bioskop', amount: 240000, type: TransactionType.expense, categoryId: 'cat_entertainment', date: DateTime(2026, 2, 15), memberId: 'user_001'),
    AppTransaction(id: 'txn_034', title: 'Periksa Dokter', amount: 350000, type: TransactionType.expense, categoryId: 'cat_health', date: DateTime(2026, 2, 20), memberId: 'user_002'),
    AppTransaction(id: 'txn_035', title: 'Belanja Baju', amount: 800000, type: TransactionType.expense, categoryId: 'cat_shopping', date: DateTime(2026, 2, 22), note: 'H&M online store', memberId: 'user_002'),
  ];
}
