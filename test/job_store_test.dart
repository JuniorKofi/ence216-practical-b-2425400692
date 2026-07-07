import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:print_ledger/job_store.dart';
import 'package:print_ledger/print_job.dart';

void main() {
  setUpAll(() async {
    // Tests run on the host machine, not a phone - use the FFI factory
    // and start from a clean database file.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final path = join(await getDatabasesPath(), JobStore.dbFileName);
    await databaseFactory.deleteDatabase(path);
  });

  test('full CRUD round trip survives in SQLite', () async {
    final store = JobStore.instance;

    // CREATE
    final id = await store.addJob(const PrintJob(
      ticketNo: 'PP-001',
      customer: 'Ama Serwaa',
      service: 'B/W Printing',
      pages: 40,
    ));
    expect(id, greaterThan(0));

    await store.addJob(const PrintJob(
      ticketNo: 'PP-002',
      customer: 'Kojo Mensah',
      service: 'Spiral Binding',
      pages: 2,
      phone: '0244000000',
    ));

    // READ
    var all = await store.jobs();
    expect(all.length, 2);

    // READ with database-level LIKE search (challenge 1)
    final hits = await store.jobs(search: 'ama');
    expect(hits.length, 1);
    expect(hits.first.ticketNo, 'PP-001');

    // UPDATE
    final edited = hits.first.copyWith(pages: 55);
    expect(await store.updateJob(edited), 1);
    final reread = await store.jobs(search: 'PP-001');
    expect(reread.first.pages, 55);

    // Duplicate ticket must be rejected, not silently replaced
    expect(
      () => store.addJob(const PrintJob(
        ticketNo: 'PP-001',
        customer: 'Someone Else',
        service: 'Photocopy',
        pages: 1,
      )),
      throwsA(isA<DatabaseException>()),
    );

    // Statistics challenge: GROUP BY happens in SQL
    final stats = await store.serviceBreakdown();
    expect(stats.length, 2);

    // DELETE
    expect(await store.removeJob(edited.id!), 1);
    all = await store.jobs();
    expect(all.length, 1);
  });
}
