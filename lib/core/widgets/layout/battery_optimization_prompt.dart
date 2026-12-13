import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BatteryOptimizationPrompt extends StatelessWidget {
  const BatteryOptimizationPrompt({super.key, required this.child});

  final Widget child;

  static const _key = 'batteryPromptShown';

  static Future<bool> _shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_key) ?? false);
  }

  static Future<void> _markShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _shouldShow(),
      builder: (context, snap) {
        if (snap.data == true) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            await _markShown();
            if (context.mounted) _show(context);
          });
        }
        return child;
      },
    );
  }

  static void _show(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('تفعيل التذكيرات', textDirection: TextDirection.rtl),
        content: const Text(
          'لضمان وصول التذكيرات في الوقت المحدد، يُرجى إيقاف تشغيل تحسين البطارية لتطبيق أذكاري من إعدادات الهاتف.\n\nالإعدادات ← التطبيقات ← أذكاري ← البطارية ← بدون قيود',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }
}
