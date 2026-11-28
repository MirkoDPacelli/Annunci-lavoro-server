import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:uuid/uuid.dart';
import '../dao/application_dao.dart';
import '../dao/company_dao.dart';
import '../dao/job_dao.dart';
import '../errors/api_exception.dart';
import '../models/job_post.dart';
import '../services/file_storage_service.dart';

class JobController {
  final JobDao _jobDao;
  final CompanyDao _companyDao;
  final ApplicationDao _applicationDao;
  final FileStorageService _fileStorageService;
  final Uuid _uuid = const Uuid();

  JobController({
    required this._jobDao,
    required this._companyDao,
    required this._applicationDao,
    required this._fileStorageService,
  });

  static const _jsonHeaders = {
    'content-type': 'application/json; charset=utf-8',
  };

  /// GET /api/jobs (pubblico)
  Future<Response> listAll(Request request) async {
    final jobs = await _jobDao.findAll();
    return Response.ok(
      jsonEncode({'jobs': jobs.map((j) => j.toJson()).toList()}),
      headers: _jsonHeaders,
    );
  }

  /// `GET /api/jobs/<id>` (pubblico)
  Future<Response> getById(Request request, String id) async {
    final job = await _jobDao.findById(id);
    if (job == null) {
      throw const ApiException(
        404,
        'Annuncio non trovato',
      );
    }
    return Response.ok(
      jsonEncode({'job': job.toJson()}),
      headers: _jsonHeaders,
    );
  }

  /// POST /api/jobs (protetto)
  Future<Response> create(Request request) async {
    final companyId = request.context['companyId'] as String;
    final company = await _companyDao.findById(companyId);
    if (company == null) {
      throw const ApiException(
        401,
        'Azienda non trovata',
      );
    }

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

    final title = (decoded['title'] as String?)?.trim() ?? '';
    final description = (decoded['description'] as String?)?.trim() ?? '';

    if (title.isEmpty) {
      throw const ApiException(
        400,
        'Il titolo è obbligatorio',
      );
    }
    if (description.isEmpty) {
      throw const ApiException(
        400,
        'La descrizione è obbligatoria',
      );
    }

    final job = JobPost(
      id: _uuid.v4(),
      companyId: company.id,
      companyName: company.name,
      title: title,
      description: description,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    await _jobDao.create(job);

    return Response(
      201,
      body: jsonEncode({'job': job.toJson()}),
      headers: _jsonHeaders,
    );
  }

  /// GET /api/company/jobs (protetto)
  Future<Response> listCompanyJobs(Request request) async {
    final companyId = request.context['companyId'] as String;
    final jobs = await _jobDao.findByCompanyId(companyId);
    return Response.ok(
      jsonEncode({'jobs': jobs.map((j) => j.toJson()).toList()}),
      headers: _jsonHeaders,
    );
  }

  /// `DELETE /api/company/jobs/<id>` (protetto)
  Future<Response> delete(Request request, String id) async {
    final companyId = request.context['companyId'] as String;
    final job = await _jobDao.findById(id);

    if (job == null) {
      throw const ApiException(
        404,
        'Annuncio non trovato',
      );
    }
    if (job.companyId != companyId) {
      throw const ApiException(
        403,
        'Non hai i permessi per eliminare questo annuncio',
      );
    }

    await _jobDao.deleteById(id);
    final removedApps = await _applicationDao.deleteByJobPostId(id);
    for (final app in removedApps) {
      await _fileStorageService.deleteCv(app.cvFilePath);
    }

    return Response.ok(
      jsonEncode({'message': 'Annuncio eliminato'}),
      headers: _jsonHeaders,
    );
  }
}