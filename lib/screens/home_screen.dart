import 'package:flutter/material.dart';

const _slate50 = Color(0xFFF8FAFC);
const _slate800 = Color(0xFF1E293B);
const _slate900 = Color(0xFF0F172A);
const _blue600 = Color(0xFF2563EB);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _slate50,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Linguo',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: _slate900,
                  ),
                ),
                const SizedBox(height: 48),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Column(
                    children: [
                      _HomeCard(
                        label: 'Moje Książki',
                        onTap: () => Navigator.pushNamed(context, '/reader'),
                      ),
                      const SizedBox(height: 16),
                      const _HomeCard(label: 'Fiszki'),
                      const SizedBox(height: 16),
                      const _HomeCard(label: 'Powtórz słowa'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _HomeCard({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              const Icon(
                Icons.menu_book_outlined,
                size: 32,
                color: _blue600,
              ),
              const SizedBox(width: 16),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _slate800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
