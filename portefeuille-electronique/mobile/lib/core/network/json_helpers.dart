/// Aides de conversion JSON dynamique -> types Dart.
Map<String, dynamic> asJsonMap(Object? value) {
  if (value is Map) {
    return value.map((key, v) => MapEntry(key.toString(), v));
  }
  return <String, dynamic>{};
}

List<dynamic> asJsonList(Object? value) {
  if (value is List) return value;
  return <dynamic>[];
}
