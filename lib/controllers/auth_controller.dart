import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:uuid/uuid.dart';
import '../dao/company_dao.dart';
import '../errors/api_exception.dart';
import '../models/company.dart';
import '../services/password_service.dart';
import '../services/token_service.dart';

class AuthController {
    final CompanyDao _companyDao;
    final PasswordService _passwordService;
    final TokenService _tokenService;
    final Uuid _uuid = const Uuid();

    AuthController({
        required CompanyDao companyDao,
        required PasswordService passwordService,
        required TokenService tokenService,
    })  : _companyDao = companyDao,
          _passwordService = passwordService,
          _tokenService = tokenService;
    
    static const _jsonHeaders = {
        'content-type': 'application/json; charset=utf-8',
    };

    /// POST /api/auth/register (pubblico)
    Future<Response> register(Request request) async {
        final body = await _readJsonBody(request);
        final name = (body['name'] as String?)?.trim() ?? '';
        final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
        final password = (body['password'] as String?) ?? '';

        if (name.isEmpty) {
            throw const ApiException(
                400,
                'Il nome dell\'azienda è obbligatorio',
            );
        }
        if (!_isValidEmail(email)) {
            throw const ApiException(
                400,
                'Email non valida',
            );
        }
        if (password.length < 6) {
            throw const ApiException(
                400,
                'La password deve contenere almeno 6 caratteri',
            );
        }

        final existing = await _companyDao.findByEmail(email);
        if (existing != null) {
            throw const ApiException(
                409,
                'Esiste già un account con questa email',
            );
        }

        final company = Company(
            id: _uuid.v4(),
            name: name,
            email: email,
            passwordHash: _passwordService.hashPassword(password),
        );

        await _companyDao.create(company);

        return Response(
            201,
            body: jsonEncode({'company': company.toPublicJson()}),
            headers: _jsonHeaders,
        );
    }

    /// POST /api/auth/login (pubblico)
    Future<Response> login(Request request) async {
        final body = await _readJsonBody(request);
        final email = (body['email'] as String?)?.trim().toLowerCase() ?? '';
        final password = (body['password'] as String?) ?? '';

        if (email.isEmpty || password.isEmpty) {
            throw const ApiException(
                400,
                'Email e password sono obbligatorie',
            );
        } 

        final company = await _companyDao.findByEmail(email);
        if (company == null || !_passwordService.verifyPassword(password, company.passwordHash)) {
            throw const ApiException(
                401,
                'Credenziali non valide',
            );
        }

        final token = _tokenService.generateToken(company.id);

        return Response.ok(
            jsonEncode({
                'token': token,
                'company': company.toPublicJson(),
            }),
            headers: _jsonHeaders,
        );
    }

    /// POST /api/auth/logout (protetto)
    Future<Response> logout(Request request) async {
        final token = request.context['token'] as String?;
        if (token != null) {
            _tokenService.revokeToken(token);
        }

        return Response.ok(
            jsonEncode({'message': 'Logout effettuato con successo'}),
            headers: _jsonHeaders,
        );
    }

    Future<Map<String, dynamic>> _readJsonBody(Request request) async {
        final raw = await request.readAsString();
        if (raw.trim().isEmpty) {
            throw const ApiException(
                400,
                'Corpo della richiesta vuoto',
            );
        }
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) {
            throw const ApiException(
                400,
                'Atteso un oggetto JSON',
            );
        }
        return decoded;
    }

    bool _isValidEmail(String email) {
        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    }
}