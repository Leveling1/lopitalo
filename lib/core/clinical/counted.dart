/// Nombre suivi de son nom, accordé : « 1 relevé », « 3 relevés ».
///
/// Chaque mot de [words] prend un « s » au-delà de un : `counted(2, 'lit
/// libre')` donne « 2 lits libres ».
String counted(int n, String words) => n < 2
    ? '$n $words'
    : '$n ${words.split(' ').map((w) => '${w}s').join(' ')}';
