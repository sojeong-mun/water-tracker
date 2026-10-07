import 'package:water_tracker/core/auth/token_storage.dart';

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this.tokens]);

  TokenPair? tokens;

  @override
  Future<TokenPair?> read() async => tokens;

  @override
  Future<void> save(TokenPair tokens) async => this.tokens = tokens;

  @override
  Future<void> clear() async => tokens = null;
}
