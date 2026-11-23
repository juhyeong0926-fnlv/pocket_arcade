import 'package:flutter/material.dart';

import 'app_colors.dart';

/// 앱 전체 ThemeData. 개별 위젯에서 색을 하드코딩하지 않도록 여기서 기본값을 정한다.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        surface: AppColors.background,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );
  }
}
