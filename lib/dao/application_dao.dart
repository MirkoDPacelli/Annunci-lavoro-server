import '../models/application.dart';
import 'json_store.dart';

class ApplicationDao {
  final JsonStore _store;

  ApplicationDao({String filePath = 'data/applications.json'})
      : _store = JsonStore(filePath);

  Future<List<Application>> findAll() async {
    final rows = await _store.readAll();
    final apps = rows.map(Application.fromJson).toList();
    apps.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return apps;
  }

  Future<Application?> findById(String id) async {
    final apps = await findAll();
    for (final a in apps) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<List<Application>> findByJobPostId(String jobPostId) async {
    final apps = await findAll();
    return apps.where((a) => a.jobPostId == jobPostId).toList();
  }

  Future<void> create(Application application) async {
    final apps = await findAll();
    apps.add(application);
    await _store.writeAll(apps.map((a) => a.toJson()).toList());
  }

  Future<List<Application>> deleteByJobPostId(String jobPostId) async {
    final apps = await findAll();
    final removed = <Application>[];
    final remaining = <Application>[];

    for (final app in apps) {
      if (app.jobPostId == jobPostId) {
        removed.add(app);
      } else {
        remaining.add(app);
      }
    }

    if (removed.isNotEmpty) {
      await _store.writeAll(remaining.map((a) => a.toJson()).toList());
    }
    return removed;
  }
}