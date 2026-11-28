import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

import 'package:annunci_server/services/discovery_service.dart';
import 'package:annunci_server/controllers/application_controller.dart';
import 'package:annunci_server/controllers/auth_controller.dart';
import 'package:annunci_server/controllers/job_controller.dart';
import 'package:annunci_server/dao/application_dao.dart';
import 'package:annunci_server/dao/company_dao.dart';
import 'package:annunci_server/dao/job_dao.dart';
import 'package:annunci_server/middleware/auth_middleware.dart';
import 'package:annunci_server/middleware/error_middleware.dart';
import 'package:annunci_server/services/file_storage_service.dart';
import 'package:annunci_server/services/password_service.dart';
import 'package:annunci_server/services/token_service.dart';

Handler _protect(Handler handler, Middleware auth) {
  return const Pipeline().addMiddleware(auth).addHandler(handler);
}

Future<void> main(List<String> args) async {
  // 1. Istanziazione DAO e servizi
  final companyDao = CompanyDao();
  final jobDao = JobDao();
  final applicationDao = ApplicationDao();

  final passwordService = PasswordService();
  final tokenService = TokenService(ttl: const Duration(hours: 2));
  final fileStorageService = FileStorageService();

  // 2. Istanziazione Controller
  final authController = AuthController(
    companyDao: companyDao,
    passwordService: passwordService,
    tokenService: tokenService,
  );
  final jobController = JobController(
    jobDao: jobDao,
    companyDao: companyDao,
    applicationDao: applicationDao,
    fileStorageService: fileStorageService,
  );
  final applicationController = ApplicationController(
    applicationDao: applicationDao,
    jobDao: jobDao,
    fileStorageService: fileStorageService,
  );

  // 3. Middleware di autenticazione per le rotte protette
  final auth = authMiddleware(tokenService);

  // 4. Configurazione rotte
  final router = Router();

  // Verifica connessione da smartphone
  router.get('/health', (Request request) {
    return Response.ok(
      jsonEncode({'status': 'ok'}),
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  // --- Rotte Autenticazione ---
  router.post('/api/auth/register', authController.register);
  router.post('/api/auth/login', authController.login);
  router.post('/api/auth/logout', _protect(authController.logout, auth));

  // --- Rotte Annunci ---
  router.get('/api/jobs', jobController.listAll);
  router.get('/api/jobs/<id>', jobController.getById);
  router.post('/api/jobs', _protect(jobController.create, auth));
  router.get('/api/company/jobs', _protect(jobController.listCompanyJobs, auth));
  router.delete(
    '/api/company/jobs/<id>',
    (Request req, String id) =>
        _protect((r) => jobController.delete(r, id), auth)(req),
  );

  // --- Rotte Candidature e CV ---
  router.post('/api/jobs/<id>/apply', applicationController.apply);

  router.get(
    '/api/company/jobs/<id>/applications',
    (Request req, String id) =>
        _protect((r) => applicationController.listForJob(r, id), auth)(req),
  );

  router.get(
    '/api/company/applications/<id>/cv',
    (Request req, String id) =>
        _protect((r) => applicationController.downloadCv(r, id), auth)(req),
  );

  // 5. Pipeline globale (log + gestione centralizzata errori)
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(errorMiddleware())
      .addHandler(router.call);

  // 6. Avvio server su tutte le interfacce IPv4 (porta 8080)
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);

  print('Server avviato sulla porta ${server.port}');
  await _printLocalIps(server.port);

  try {
    await DiscoveryService().start(server.port);
    print('Auto-discovery UDP attivo sulla porta ${DiscoveryService.discoveryPort}');
  } catch (e) {
    print('Avviso: auto-discovery UDP non avviato ($e). Il server HTTP resta attivo.');
  }
}

Future<void> _printLocalIps(int port) async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
    includeLoopback: false,
  );
  print('Indirizzi raggiungibili in rete locale (usa quello dell\'hotspot):');
  for (final iface in interfaces) {
    for (final addr in iface.addresses) {
      print('  - [${iface.name}] http://${addr.address}:$port');
    }
  }
}