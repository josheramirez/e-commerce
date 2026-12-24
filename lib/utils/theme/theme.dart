import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/theme/custom_themes/appBar_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/buttom_sheet_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/checkbox_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/chip_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/elevated_button_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/outline_button_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/text_field_theme.dart';
import 'package:e_commerce/utils/theme/custom_themes/text_theme.dart';
import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Neutral backgrounds, with the brand colors on top
  static final _lightColors = ColorScheme.fromSeed(
    seedColor: UColors.primary,
    dynamicSchemeVariant: DynamicSchemeVariant.neutral,
  ).copyWith(
    primary: UColors.primaryDark,
    onPrimary: UColors.white,
    secondary: UColors.secondary,
    onSecondary: UColors.black,
    surface: UColors.white,
    onSurface: UColors.dark,
    surfaceTint: Colors.transparent,
  );

  // Amber is easier to read than orange on a dark background
  static final _darkColors = ColorScheme.fromSeed(
    seedColor: UColors.primary,
    brightness: Brightness.dark,
    dynamicSchemeVariant: DynamicSchemeVariant.neutral,
  ).copyWith(
    primary: UColors.secondary,
    onPrimary: UColors.black,
    secondary: UColors.secondary,
    onSecondary: UColors.black,
    surface: UColors.dark,
    onSurface: UColors.white,
    surfaceTint: Colors.transparent,
  );

  static final _navigationBarTheme = NavigationBarThemeData(
    indicatorColor: UColors.primary,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? UColors.white : UColors.primary,
      ),
    ),
  );

  // Side menu of the computers, with the same colors
  static const _navigationRailTheme = NavigationRailThemeData(
    indicatorColor: UColors.primary,
    selectedIconTheme: IconThemeData(color: UColors.white),
    unselectedIconTheme: IconThemeData(color: UColors.primary),
  );

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    brightness: Brightness.light,
    colorScheme: _lightColors,
    navigationBarTheme: _navigationBarTheme,
    navigationRailTheme: _navigationRailTheme,
    primaryColor: UColors.primary,
    disabledColor: UColors.grey,
    textTheme: UTextTheme.lightTextTheme,
    chipTheme: UChipTheme.lightChipTheme,
    scaffoldBackgroundColor: UColors.white,
    appBarTheme: UAppBarTheme.lightAppBarTheme,
    checkboxTheme: UCheckboxTheme.lightCheckboxTheme,
    bottomSheetTheme: UBottomSheetTheme.lightBottomSheetTheme,
    elevatedButtonTheme: UElevatedButtonTheme.lightElevatedButtonTheme,
    outlinedButtonTheme: UOutlinedButtonTheme.lightOutlinedButtonTheme,
    inputDecorationTheme: UTextFormFieldTheme.lightInputDecorationTheme,
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    brightness: Brightness.dark,
    colorScheme: _darkColors,
    navigationBarTheme: _navigationBarTheme,
    navigationRailTheme: _navigationRailTheme,
    primaryColor: UColors.primary,
    disabledColor: UColors.grey,
    textTheme: UTextTheme.darkTextTheme,
    chipTheme: UChipTheme.darkChipTheme,
    scaffoldBackgroundColor: UColors.dark,
    appBarTheme: UAppBarTheme.darkAppBarTheme,
    checkboxTheme: UCheckboxTheme.darkCheckboxTheme,
    bottomSheetTheme: UBottomSheetTheme.darkBottomSheetTheme,
    elevatedButtonTheme: UElevatedButtonTheme.darkElevatedButtonTheme,
    outlinedButtonTheme: UOutlinedButtonTheme.darkOutlinedButtonTheme,
    inputDecorationTheme: UTextFormFieldTheme.darkInputDecorationTheme,
  );
}
