import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../mock/mock_data.dart';
import '../models/family_member.dart';

class AuthState {
  final bool isLoggedIn;
  final FamilyMember? currentUser;

  const AuthState({this.isLoggedIn = false, this.currentUser});
}

final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier());

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState());

  Future<void> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));
    state = AuthState(isLoggedIn: true, currentUser: MockData.familyMembers.first);
  }

  Future<void> register(String name, String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 1000));
    state = AuthState(isLoggedIn: true, currentUser: MockData.familyMembers.first);
  }

  void logout() => state = const AuthState();
}
