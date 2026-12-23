final Map<String, String> _values = {};

String? readSessionValue(String key) => _values[key];

void writeSessionValue(String key, String value) => _values[key] = value;

void removeSessionValue(String key) => _values.remove(key);
