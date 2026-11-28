import '../models/job_post.dart';
import 'json_store.dart';

class JobDao {
  final JsonStore _store;

  JobDao({String filePath = 'data/jobs.json'}) : _store = JsonStore(filePath);

  Future<List<JobPost>> findAll() async {
    final rows = await _store.readAll();
    final jobs = rows.map(JobPost.fromJson).toList();
    // Ordina dal più recente al meno
    jobs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return jobs;
  }

  Future<JobPost?> findById(String id) async {
    final jobs = await findAll();
    for (final j in jobs) {
      if (j.id == id) return j;
    }
    return null;
  }

  Future<List<JobPost>> findByCompanyId(String companyId) async {
    final jobs = await findAll();
    return jobs.where((j) => j.companyId == companyId).toList();
  }

  Future<void> create(JobPost job) async {
    final jobs = await findAll();
    jobs.add(job);
    await _store.writeAll(jobs.map((j) => j.toJson()).toList());
  }

  Future<bool> deleteById(String id) async {
    final jobs = await findAll();
    final initialLength = jobs.length;
    jobs.removeWhere((j) => j.id == id);
    if (jobs.length == initialLength) return false;
    await _store.writeAll(jobs.map((j) => j.toJson()).toList());
    return true;
  }
}