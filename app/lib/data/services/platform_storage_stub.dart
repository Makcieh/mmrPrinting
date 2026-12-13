final Map<String, String> _memoryStore = {};

String? readStorage(String key) => _memoryStore[key];

void writeStorage(String key, String value) {
  _memoryStore[key] = value;
}

void deleteStorage(String key) {
  _memoryStore.remove(key);
}
