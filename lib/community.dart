import 'ui.dart';
import 'lang.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';
import 'account.dart';

const openings = {
  'v1': 'Volunteer: weekend dog walking, Islamabad (demo)',
  'v2': 'Volunteer: adoption day photography, Lahore (demo)',
  'f1': 'Foster: two weeks with a young cat, Rawalpindi (demo)',
};

class Community extends StatelessWidget {
  const Community({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Community')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () { if (signedIn(context)) open(context, const Report()); },
          label: const Tx('New report'),
        ),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 90), children: [
            const Tx('Reports stay on this phone and reach no rescuer. In an emergency, contact a vet or rescue service directly.'),
            for (final r in store.reports.reversed)
              Card(
                child: ListTile(
                  title: Text('${r['kind']}: ${r['details']}'),
                  subtitle: Text('${r['place']} · ${r['contact']}${r['closed'] == null ? '' : ' · Resolved'}'),
                  trailing: r['closed'] != null ? null : TextButton(onPressed: () async { if (await confirm(context, 'Mark this report as resolved?')) store.closeReport(r); }, child: const Tx('Resolve')),
                ),
              ),
            Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Tx('Volunteer and foster', style: title)),
            for (final o in openings.entries)
              ListTile(
                title: Text(o.value),
                subtitle: store.interests.contains(o.key) ? Text(store.decisions[o.key] ?? 'Pending') : null,
                trailing: FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
                  onPressed: () async {
                    if (!signedIn(context)) return;
                    if (store.interests.contains(o.key) && !await confirm(context, 'Withdraw this request?')) return;
                    store.toggleInterest(o.key);
                  },
                  child: Text(store.interests.contains(o.key) ? 'Withdraw' : 'Apply'),
                ),
              ),
          ]),
        ),
      );
}

class Report extends StatefulWidget {
  const Report({super.key});
  @override
  State<Report> createState() => _ReportState();
}

class _ReportState extends State<Report> {
  final form = GlobalKey<FormState>();
  final data = <String, String>{'kind': 'Lost pet'};
  Widget field(String key, String label) => TextFormField(
        decoration: InputDecoration(labelText: label),
        validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
        onSaved: (v) => data[key] = v!.trim(),
      );
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('New report')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              DropdownButton<String>(
                value: data['kind'],
                isExpanded: true,
                items: [for (final k in ['Lost pet', 'Found pet', 'Rescue request']) DropdownMenuItem(value: k, child: Text(k))],
                onChanged: (v) => setState(() => data['kind'] = v!),
              ),
              field('details', 'Animal and condition'),
              field('place', 'General area (not a home address)'),
              field('contact', 'Contact number'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  form.currentState!.save();
                  store.addReport(data);
                  Navigator.pop(context);
                },
                child: const Tx('Save report'),
              ),
            ]),
          ),
        ),
      );
}
