import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const List<Color> kSeedColors = [
  Color(0xFF795C43),
  Color(0xFF9A5E45),
  Color(0xFF556B5D),
  Color(0xFF59677D),
  Colors.teal,
  Colors.indigo,
  Colors.deepPurple,
  Colors.pink,
  Colors.red,
  Colors.orange,
  Colors.amber,
  Colors.green,
  Colors.blue,
  Colors.brown,
  Colors.blueGrey,
];

/// '' = fonte padrão do dispositivo.
const List<String> kFontFamilies = [
  '',
  'Lora',
  'Lato',
  'Merriweather',
  'Nunito',
  'Roboto Mono',
  'Atkinson Hyperlegible',
];

/// Estilo de uma fonte do Google Fonts (ou null se não existir).
TextStyle? fontPreviewStyle(String family) {
  if (family.isEmpty) return null;
  try {
    return GoogleFonts.getFont(family);
  } catch (_) {
    return null;
  }
}
