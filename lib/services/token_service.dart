import 'package:uuid/uuid.dart';

class _TokenSession {
  final String companyId;
  final DateTime expiresAt;

  const _TokenSession({
    required this.companyId,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class TokenService {
  final Uuid _uuid = const Uuid();
  final Duration ttl;
  final Map<String, _TokenSession> _sessions = {}; // token -> sessione

  TokenService({this.ttl = const Duration(hours: 24)});

  String generateToken(String companyId) {
    _purgeExpired();
    final token = _uuid.v4();
    _sessions[token] = _TokenSession(
      companyId: companyId,
      expiresAt: DateTime.now().add(ttl),
    );
    return token;
  }

  String? verifyToken(String token) {
    final session = _sessions[token];
    if (session == null) return null;

    if (session.isExpired) {
      _sessions.remove(token);
      return null;
    }

    return session.companyId;
  }

  void revokeToken(String token) {
    _sessions.remove(token);
  }

  void _purgeExpired() {
    _sessions.removeWhere((_, session) => session.isExpired);
  }
}