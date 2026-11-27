import '../models/company.dart';
import 'json_store.dart';

class CompanyDao {
    final JsonStore _store;

    CompanyDao({String filePath = 'data/companies.json'})
        : _store = JsonStore(filePath);

    Future<List<Company>> findAll() async {
        final rows = await _store.readAll();
        return rows.map(Company.fromJson).toList();
    }

    Future<Company?> findById(String id) async {
        final companies = await findAll();
        for (final c in companies) {
            if (c.id == id) return c;
        }
        return null;
    }

    Future<Company?> findByEmail(String email) async {
        final normalized = email.trim().toLowerCase();
        final companies = await findAll();
        for (final c in companies) {
            if (c.email.trim().toLowerCase() == normalized) return c;
        }
        return null;
    }

    Future<void> create(Company company) async {
        final companies = await findAll();
        companies.add(company);
        await _store.writeAll(companies.map((c) => c.toJson()).toList());
    }
}