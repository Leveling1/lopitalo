/// Comparaison locale sans distinction de casse, d'accents ou d'espaces.
String normalizeSearch(String value) {
  const accents = 'àâäéèêëîïôöùûüç';
  const plain = 'aaaeeeeiioouuuc';
  return value
      .toLowerCase()
      .trim()
      .split('')
      .map((letter) {
        final index = accents.indexOf(letter);
        return index < 0 ? letter : plain[index];
      })
      .join()
      .replaceAll(RegExp(r'\s+'), ' ');
}
