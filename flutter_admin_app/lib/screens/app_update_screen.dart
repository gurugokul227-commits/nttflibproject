import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import '../models/app_update_info.dart';
import '../theme/app_theme.dart';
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
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppConstants.darkBgMain : const Color(0xFFF8FAFC),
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
