/// Adresse de l'API utilisée tant que l'utilisateur n'en a pas choisi une autre
/// sur l'écran de connexion. À la compilation, on peut la fixer ainsi :
/// flutter build apk --release --dart-define=API_URL=http://192.168.1.20:3000
///
/// Par défaut : 10.0.2.2, c'est-à-dire l'ordinateur vu depuis l'émulateur Android.
const String defaultApiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:3000',
);

/// Nettoie l'adresse saisie. Renvoie null si elle est inutilisable.
String? normalizeApiUrl(String input) {
  var value = input.trim();
  if (value.isEmpty) return null;
  if (!value.contains('://')) value = 'http://$value';
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.host.isEmpty ||
      (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  return uri.origin;
}
