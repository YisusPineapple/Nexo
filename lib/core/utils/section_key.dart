import 'package:flutter/widgets.dart';

/// Computes the normalized single-character alphabetical section key used by
/// SQL grouping (`songs.section_key`) and in-memory rail indexes.
String computeSectionKey(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return '#';
  }
  final firstChar = trimmed.characters.first.toUpperCase();

  if (RegExp(r'[0-9]').hasMatch(firstChar)) {
    return '#';
  }

  const withDia = 'ÀÁÂÃÄÅÈÉÊËÌÍÎÏÒÓÔÕÖÙÚÛÜÑ';
  const withoutDia = 'AAAAAAEEEEIIIIOOOOOUUUUN';
  final diaIndex = withDia.indexOf(firstChar);
  if (diaIndex != -1) {
    return withoutDia[diaIndex];
  }

  if (RegExp(r'[A-ZА-Я]').hasMatch(firstChar)) {
    return firstChar;
  }

  return '#';
}
