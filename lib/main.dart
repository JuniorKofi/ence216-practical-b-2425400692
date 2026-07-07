import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'job_store.dart';
import 'print_job.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // sqflite only ships for Android/iOS; desktop needs the FFI factory
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  runApp(const LedgerApp());
}

class LedgerApp extends StatelessWidget {
  const LedgerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'PrintPoint Ledger',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: const Color(0xFF9C27B0),
          scaffoldBackgroundColor: Colors.black,
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black,
            centerTitle: false,
          ),
        ),
        home: const LedgerPage(),
      );
}

class LedgerPage extends StatefulWidget {
  const LedgerPage({super.key});

  @override
  State<LedgerPage> createState() => _LedgerPageState();
}

class _LedgerPageState extends State<LedgerPage> {
  final _store = JobStore.instance;
  final _searchCtrl = TextEditingController();

  List<PrintJob> _jobs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
    _searchCtrl.addListener(() => _refresh());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final data = await _store.jobs(search: _searchCtrl.text.trim());
    if (!mounted) return;
    setState(() {
      _jobs = data;
      _loading = false;
    });
  }

  void _toast(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _openEditor({PrintJob? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => JobEditorDialog(existing: existing),
    );
    if (saved == true) {
      await _refresh();
      if (mounted) _toast(existing == null ? 'Job recorded' : 'Job updated');
    }
  }

  Future<bool> _confirmDelete(PrintJob job) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ticket ${job.ticketNo}?'),
        content: Text('${job.customer} — ${job.service}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    return sure == true;
  }

  Future<void> _delete(PrintJob job) async {
    await _store.removeJob(job.id!);
    await _refresh();
    if (!mounted) return;
    _toast(
      'Ticket ${job.ticketNo} deleted',
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () async {
          await _store.addJob(job);
          _refresh();
        },
      ),
    );
  }

  Future<void> _showBreakdown() async {
    final rows = await _store.serviceBreakdown();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jobs by service'),
        content: rows.isEmpty
            ? const Text('The ledger is empty.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final r in rows)
                      ListTile(
                        dense: true,
                        title: Text('${r['service']}'),
                        subtitle: Text('${r['totalPages']} pages in total'),
                        trailing:
                            CircleAvatar(radius: 14, child: Text('${r['n']}')),
                      ),
                  ],
                ),
              ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PrintPoint Ledger'),
        actions: [
          IconButton(
            icon: const Icon(Icons.insights_outlined),
            tooltip: 'Jobs by service',
            onPressed: _showBreakdown,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search customer or ticket...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _searchCtrl.clear,
                      ),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _refresh,
                    child: _jobs.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 120),
                              Icon(Icons.receipt_long_outlined,
                                  size: 56, color: scheme.primary),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(_searchCtrl.text.isEmpty
                                    ? 'Ledger is empty — record the first job'
                                    : 'No job matches your search'),
                              ),
                            ],
                          )
                        : ListView.builder(
                            itemCount: _jobs.length,
                            itemBuilder: (context, i) {
                              final job = _jobs[i];
                              return Dismissible(
                                key: ValueKey(job.id),
                                direction: DismissDirection.endToStart,
                                confirmDismiss: (_) => _confirmDelete(job),
                                onDismissed: (_) => _delete(job),
                                background: Container(
                                  color: scheme.errorContainer,
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  child: Icon(Icons.delete_outline,
                                      color: scheme.onErrorContainer),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: scheme.primaryContainer,
                                    child: Text(
                                      job.ticketNo.length >= 2
                                          ? job.ticketNo.substring(
                                              job.ticketNo.length - 2)
                                          : job.ticketNo,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: scheme.onPrimaryContainer),
                                    ),
                                  ),
                                  title: Text(job.customer),
                                  subtitle: Text(
                                      '${job.ticketNo} — ${job.service} — ${job.pages} pages'
                                      '${job.phone == null || job.phone!.isEmpty ? '' : ' — ${job.phone}'}'),
                                  onTap: () => _openEditor(existing: job),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.receipt_long_outlined),
        label: const Text('Record job'),
      ),
    );
  }
}

class JobEditorDialog extends StatefulWidget {
  final PrintJob? existing;
  const JobEditorDialog({super.key, this.existing});

  @override
  State<JobEditorDialog> createState() => _JobEditorDialogState();
}

class _JobEditorDialogState extends State<JobEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ticketCtrl;
  late final TextEditingController _customerCtrl;
  late final TextEditingController _pagesCtrl;
  late final TextEditingController _phoneCtrl;
  late String _service;

  static const services = [
    'B/W Printing',
    'Colour Printing',
    'Photocopy',
    'Spiral Binding',
    'Lamination (A4)',
    'Scan to Email',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _ticketCtrl = TextEditingController(text: e?.ticketNo ?? '');
    _customerCtrl = TextEditingController(text: e?.customer ?? '');
    _pagesCtrl = TextEditingController(text: e?.pages.toString() ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _service = e?.service ?? services.first;
  }

  @override
  void dispose() {
    _ticketCtrl.dispose();
    _customerCtrl.dispose();
    _pagesCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final job = PrintJob(
      id: widget.existing?.id,
      ticketNo: _ticketCtrl.text.trim().toUpperCase(),
      customer: _customerCtrl.text.trim(),
      service: _service,
      pages: int.parse(_pagesCtrl.text.trim()),
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
    );

    try {
      if (widget.existing == null) {
        await JobStore.instance.addJob(job);
      } else {
        await JobStore.instance.updateJob(job);
      }
      if (mounted) Navigator.pop(context, true);
    } on DatabaseException catch (e) {
      if (mounted && e.isUniqueConstraintError()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Ticket ${job.ticketNo} already exists in the ledger')),
        );
      } else {
        rethrow;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return AlertDialog(
      title: Text(
          isNew ? 'Record job' : 'Edit ticket ${widget.existing!.ticketNo}'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _ticketCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                    labelText: 'Ticket no. (e.g. PP-041)'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ticket is required'
                    : null,
              ),
              TextFormField(
                controller: _customerCtrl,
                decoration: const InputDecoration(labelText: 'Customer name'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Customer is required'
                    : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: _service,
                decoration: const InputDecoration(labelText: 'Service'),
                items: [
                  for (final s in services)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => setState(() => _service = v!),
              ),
              TextFormField(
                controller: _pagesCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pages / items'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n <= 0) return 'Enter a number above zero';
                  return null;
                },
              ),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'Phone (optional)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: Text(isNew ? 'Save' : 'Update')),
      ],
    );
  }
}
