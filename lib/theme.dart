import 'package:flutter/material.dart';

const bg = Color(0xFF0F0D22);
const panel = Color(0xFF1A1735);
const line = Color(0xFF2C2852);
const muted = Color(0xFFA9A4CC);
const green = Color(0xFF35D07F);
const gold = Color(0xFFFFC83D);
const cyan = Color(0xFF27D7E0);

const accents = [Color(0xFF7C4DFF), Color(0xFF0FA3A8), Color(0xFFD9741C)];
const accentLevels = [1, 5, 10];

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.gradient, this.border, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Gradient? gradient;
  final Color? border;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: padding,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: panel,
            gradient: gradient,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border ?? line),
          ),
          child: child,
        ),
      );
}

class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.label, required this.icon, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );
}

class Header extends StatelessWidget {
  const Header(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18, top: 6),
        child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      );
}
