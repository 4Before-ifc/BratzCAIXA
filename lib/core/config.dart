/// Endereço base da API BratzCORE.
///
/// Definido em tempo de build com `--dart-define=API_BASE_URL=...`.
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:5000/bratz',
);
