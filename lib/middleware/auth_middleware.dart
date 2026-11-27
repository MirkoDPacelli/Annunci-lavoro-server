import 'package:shelf/shelf.dart';
import '../errors/api_exception.dart';
import '../services/token_service.dart';

Middleware authMiddleware(TokenService tokenService) {
    return (Handler innerHandler) {
        return (Request request) async {
            final authHeader = request.headers['authorization'];
            if (authHeader == null || !authHeader.startsWith('Bearer ')) {
                throw const ApiException(
                    401,
                    'Token di autenticazione mancante o non valido',
                );
            }

            final token = authHeader.substring(7).trim();
            if (token.isEmpty) {
                throw const ApiException(
                    401, 
                    'Token di autenticazione vuoto'
                );
            }

            final companyId = tokenService.verifyToken(token);
            if (companyId == null) {
                throw const ApiException(
                    401,
                    'Sessione scaduta o token non valido'
                );
            }

            final updatedRequest = request.change(
                context: {
                    'companyId': companyId,
                    'token': token,
                },
            );

            return innerHandler(updatedRequest);
        };
    };
}