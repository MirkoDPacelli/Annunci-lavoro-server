import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../errors/api_exception.dart';

Middleware errorMiddleware() {
    return (Handler innerHandler) {
        return (Request request) async {
            try {
                return await innerHandler(request);
            } on HijackException {
                rethrow;
            } on ApiException catch (e) {
                return Response(
                    e.statusCode,
                    body: jsonEncode({'error': e.message}),
                    headers: {'content-type': 'application/json; charset=utf-8'},
                );
            } on FormatException catch (e) {
                //Intercettazione JSON errati
                return Response(
                    400,
                    body: jsonEncode({'error': 'Formato dati non valido: ${e.message}'}),
                    headers: {'content-type': 'application/json; charset=utf-8'},
                );
            } catch (e, stackTrace) {
                print('Errore interno non gestito: $e\n$stackTrace');
                return Response.internalServerError(
                    body: jsonEncode({'error': 'Errore interno del server'}),
                    headers: {'content-type': 'application/json; charset=utf-8'},
                );
            }
        };
    };
}