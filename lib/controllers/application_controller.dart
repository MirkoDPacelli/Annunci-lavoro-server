import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:uuid/uuid.dart';
import '../dao/application_dao.dart';
import '../dao/job_dao.dart';
import '../errors/api_exception.dart';
import '../models/application.dart';
import '../services/file_storage_service.dart';

class ApplicationController {
    final ApplicationDao _applicationDao;
    final JobDao _jobDao;
    final FileStorageService _fileStorageService;
    final Uuid _uuid = const Uuid();

    static const int _maxCvSizeBytes = 10 * 1024 * 1024; // 10 MB
    
    ApplicationController({
        required ApplicationDao applicationDao,
        required JobDao jobDao,
        required FileStorageService fileStorageService,
    })  : _applicationDao = applicationDao,
          _jobDao = jobDao,
          _fileStorageService = fileStorageService;

    static const _jsonHeaders = {
        'content-type': 'application/json; charset=utf-8',
    };

    /// POST /api/jobs/<id>/apply (pubblico, multipart/form-data)
    Future<Response> apply(Request request, String jobId) async {
        final job = await _jobDao.findById(jobId);
        if (job == null) {
            throw const ApiException(
                404,
                'Annuncio non trovato',
            );
        }

        final formDataRequest = request.formData();
        if (formDataRequest == null) {
            throw const ApiException(
                400,
                'La richiesta deve essere di tipo multipart/form-data',
            );
        }

        String firstName = '';
        String lastName = '';
        String email = '';
        List<int>? cvBytes;
        String? cvFileName;

        await for (final form in formDataRequest.formData) {
            switch (form.name) {
                case 'firstName':
                    firstName = (await form.part.readString()).trim();
                    break;
                case 'lastName':
                    lastName = (await form.part.readString()).trim();
                    break;
                case 'email':
                    email = (await form.part.readString()).trim().toLowerCase();
                    break;
                case 'cv':
                    cvFileName = form.filename;
                    cvBytes = await form.part.readBytes();
                    break;
                default:
                    //Consuma eventuali campi extra per non bloccare lo stream
                    await form.part.drain<void>();
            }
        }

        if (firstName.isEmpty || lastName.isEmpty) {
            throw const ApiException(
                400,
                'Nome e cognome sono obbligatori',
            );
        }
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
            throw const ApiException(
                400,
                'Email del candidato non valida',
            );
        }
        if (cvBytes == null || cvBytes.isEmpty) {
            throw const ApiException(
                400,
                'Il file del curriculum è obbligatorio',
            );
        }
        if (cvBytes.length > _maxCvSizeBytes) {
            throw const ApiException(
                413,
                'Il file supera la dimensione massima di 10 MB',
            );
        }

        final safeOriginalName =
            (cvFileName != null && cvFileName.trim().isNotEmpty)
                ? cvFileName.trim()
                : 'curriculum.pdf';
        
        if (!safeOriginalName.toLowerCase().endsWith('.pdf')) {
            throw const ApiException(
                400,
                'Sono accettati solo file in formato PDF',
            );
        }

        final savedPath = await _fileStorageService.saveCv(cvBytes, safeOriginalName);

        final application = Application(
            id: _uuid.v4(),
            jobPostId: jobId,
            firstName: firstName,
            lastName: lastName,
            email: email,
            cvFileName: safeOriginalName,
            cvFilePath: savedPath,
            createdAt: DateTime.now().toUtc().toIso8601String(),
        );

        await _applicationDao.create(application);

        return Response(
            201,
            body: jsonEncode({'application': application.toPublicJson()}),
            headers: _jsonHeaders,
        );
    }

    /// GET /api/company/jobs/<id>/applications (protetto)
    Future<Response> listForJob(Request request, String jobId) async {
        final companyId = request.context['companyId'] as String;
        final job = await _jobDao.findById(jobId);

        if (job == null) {
            throw const ApiException(
                404,
                'Annuncio non trovato',
            );
        }
        if (job.companyId != companyId) {
            throw const ApiException(
                403,
                'Non hai i permessi per vedere le candidature di questo annuncio',
            );
        }

        final applications = await _applicationDao.findByJobPostId(jobId);
        return Response.ok(
            jsonEncode({
                'applications': applications.map((a) => a.toPublicJson()).toList(),
            }),
            headers: _jsonHeaders,
        );
    }

    /// GET /api/company/applications/<id>/cv (protetto)
    Future<Response> downloadCv(Request request, String applicationId) async {
        final companyId = request.context['companyId'] as String;
        final application = await _applicationDao.findById(applicationId);

        if (application == null) {
            throw const ApiException(
                404,
                'Candidatura non trovata',
            );
        }

        final job = await _jobDao.findById(application.jobPostId);
        if (job == null || job.companyId != companyId) {
            throw const ApiException(
                403,
                'Non hai i permessi per scaricare questo curriculum',
            );
        }

        final bytes = await _fileStorageService.readCv(application.cvFilePath);
        if (bytes == null) {
            throw const ApiException(
                404,
                'File del curriculum non trovato sul server',
            );
        }

        final sanitizedHeaderName = application.cvFileName.replaceAll(RegExp(r'["\r\n]'), '_');

        return Response.ok(
            bytes,
            headers: {
                'content-type': 'application/pdf',
                'content-disposition': 'inline; filename="$sanitizedHeaderName"',
            },
        );
    }
}