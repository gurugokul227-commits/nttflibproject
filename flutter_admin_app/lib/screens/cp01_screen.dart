import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import 'course_material_explorer.dart';

class CP01Screen extends StatelessWidget {
  const CP01Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CourseMaterialExplorer(
      courseCode: 'CP01',
      courseTitle: 'Tool Engineering & Digital Manufacturing',
      themeColor: AppConstants.accentOrange,
    );
  }
}
