import 'package:flutter/material.dart';
import '../config/app_constants.dart';
import 'course_material_explorer.dart';

class CP08Screen extends StatelessWidget {
  const CP08Screen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CourseMaterialExplorer(
      courseCode: 'CP08',
      courseTitle: 'Computer Engineering & IT Infrastructure',
      themeColor: AppConstants.royalBlue,
    );
  }
}
