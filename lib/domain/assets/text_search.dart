/// Normalização de texto usada pela busca: sem acento, sem caixa, por palavra.
library;

const Map<String, String> _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

final RegExp _separators = RegExp('[^a-z0-9]+');

/// Minúsculas e sem acentos: `Vibração` vira `vibracao`.
String foldText(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}

/// Palavras de [text] já normalizadas: `Motor-H12 (reserva)` vira
/// `[motor, h12, reserva]`.
List<String> splitWords(String text) => [
  for (final word in foldText(text).split(_separators))
    if (word.isNotEmpty) word,
];
