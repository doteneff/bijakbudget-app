import 'package:flutter/material.dart';
import '../../core/widgets/ui.dart';

/// Left-aligned, scrollable column shared by the sign-in screens.
class AuthScaffold extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;
  final PreferredSizeWidget? appBar;

  const AuthScaffold(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.children,
      this.appBar});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Aura(
                    radius: 36,
                    padding: const EdgeInsets.fromLTRB(26, 72, 26, 26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 38,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.8)),
                        const SizedBox(height: 8),
                        Text(subtitle),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? validateEmail(String? v) =>
    RegExp(r'^\S+@\S+\.\S+$').hasMatch(v?.trim() ?? '')
        ? null
        : 'Masukkan email yang benar';
