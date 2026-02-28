import 'package:flutter/material.dart';

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1A5276), // 深藍色，呼應古典氣質
    brightness: Brightness.light,
  ),
  useMaterial3: true,
  appBarTheme: const AppBarTheme(
    centerTitle: false,
    scrolledUnderElevation: 1,
  ),
  cardTheme: CardTheme(
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Colors.grey.shade200),
    ),
  ),
  chipTheme: const ChipThemeData(
    showCheckmark: false,
  ),
);

// 來源書目對應的顏色標籤
const sourceColors = {
  '《寧波方言詞典》湯版（1997）': Color(0xFF1565C0),
  '《宁波方言词典》朱版（1996）': Color(0xFF2E7D32),
  '《阿拉寧波話·修訂版》詞彙（2016）': Color(0xFF6A1B9A),
  '《阿拉寧波話·修訂版》俗語（2016）': Color(0xFF6A1B9A),
  '《鄞縣通志》（1937-1951）': Color(0xFF795548),
  '吳語學堂寧波話詞表': Color(0xFF00838F),
};

Color sourceColor(String sourceName) =>
    sourceColors[sourceName] ?? const Color(0xFF546E7A);
