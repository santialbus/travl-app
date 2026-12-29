import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fonts that cover native country names and mottos on Flutter web.
///
/// Inter and the platform UI fonts miss several scripts used by CLDR native
/// names (Japanese, Korean, Chinese, Arabic, Indic, Southeast Asian, …).
List<String> passportStampFontFallbacks() {
  return [
    GoogleFonts.notoSans().fontFamily!,
    GoogleFonts.notoSansJp().fontFamily!,
    GoogleFonts.notoSansKr().fontFamily!,
    GoogleFonts.notoSansSc().fontFamily!,
    GoogleFonts.notoSansTc().fontFamily!,
    GoogleFonts.notoSansArabic().fontFamily!,
    GoogleFonts.notoSansHebrew().fontFamily!,
    GoogleFonts.notoSansDevanagari().fontFamily!,
    GoogleFonts.notoSansBengali().fontFamily!,
    GoogleFonts.notoSansThai().fontFamily!,
    GoogleFonts.notoSansGeorgian().fontFamily!,
    GoogleFonts.notoSansArmenian().fontFamily!,
    GoogleFonts.notoSansEthiopic().fontFamily!,
    GoogleFonts.notoSansKhmer().fontFamily!,
    GoogleFonts.notoSansLao().fontFamily!,
    GoogleFonts.notoSansMyanmar().fontFamily!,
    GoogleFonts.notoSansSinhala().fontFamily!,
    GoogleFonts.notoSansTamil().fontFamily!,
    GoogleFonts.notoSansGujarati().fontFamily!,
  ];
}

List<TextStyle> passportStampFontLoaders() {
  return [
    GoogleFonts.notoSans(),
    GoogleFonts.notoSansJp(),
    GoogleFonts.notoSansKr(),
    GoogleFonts.notoSansSc(),
    GoogleFonts.notoSansTc(),
    GoogleFonts.notoSansArabic(),
    GoogleFonts.notoSansHebrew(),
    GoogleFonts.notoSansDevanagari(),
    GoogleFonts.notoSansBengali(),
    GoogleFonts.notoSansThai(),
    GoogleFonts.notoSansGeorgian(),
    GoogleFonts.notoSansArmenian(),
    GoogleFonts.notoSansEthiopic(),
    GoogleFonts.notoSansKhmer(),
    GoogleFonts.notoSansLao(),
    GoogleFonts.notoSansMyanmar(),
    GoogleFonts.notoSansSinhala(),
    GoogleFonts.notoSansTamil(),
    GoogleFonts.notoSansGujarati(),
  ];
}

TextStyle passportStampTextStyle({
  required Color color,
  required double fontSize,
  FontWeight fontWeight = FontWeight.w600,
  FontStyle fontStyle = FontStyle.normal,
  double letterSpacing = 0,
  double height = 1.15,
}) {
  return GoogleFonts.notoSans(
    color: color,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontStyle: fontStyle,
    letterSpacing: letterSpacing,
    height: height,
  ).copyWith(
    fontFamilyFallback: passportStampFontFallbacks(),
  );
}
