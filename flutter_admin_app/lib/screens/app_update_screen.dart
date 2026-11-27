import 'package:flutter/material.dart';
import '../models/app_update_info.dart';
import '../widgets/app_update_dialog.dart';

class AppUpdateScreen extends StatelessWidget {
  final AppUpdateInfo? updateInfo;
  final bool isMandatory;

  const AppUpdateScreen({
    super.key,
    this.updateInfo,
    this.isMandatory = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: AppUpdateDialog(
            updateInfo: updateInfo,
            isMandatory: isMandatory,
          ),
        ),
      ),
    );
  }
}
