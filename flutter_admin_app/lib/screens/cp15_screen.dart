import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import 'course_material_explorer.dart';

class CP15Screen extends StatelessWidget {
  const CP15Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CourseMaterialExplorer(
      courseCode: 'CP15',
      courseTitle: 'Mechatronics Engineering & Smart Factory',
      themeColor: AppConstants.statusPurple,
    );
  }
}
