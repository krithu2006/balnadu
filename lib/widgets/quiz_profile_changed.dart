import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../screens/home_screen.dart';

class QuizProfileChanged extends StatelessWidget {
  const QuizProfileChanged({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('quiz_profile_changed'.tr, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Get.offAll(() => HomeScreen()),
                child: Text('back_to_home'.tr),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
