import 'lang.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';
import 'community.dart';

/// Short form that saves every field as text.
class SimpleForm extends StatefulWidget {
  const SimpleForm(this.heading, this.fields, this.onSave, {super.key});
  final String heading;
  final List<String> fields;
  final void Function(Map<String, String>) onSave;
  @override
  State<SimpleForm> createState() => _SimpleFormState();
}

class _SimpleFormState extends State<SimpleForm> {
  final form = GlobalKey<FormState>();
  final data = <String, String>{};
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.heading)),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    decoration: InputDecoration(labelText: f),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                    onSaved: (v) => data[f] = v!.trim(),
                  ),
                ),
              FilledButton(
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  form.currentState!.save();
                  widget.onSave(data);
                  Navigator.pop(context);
                },
                child: const Tx('Save'),
              ),
            ]),
          ),
        ),
      );
}

class Directory extends StatelessWidget {
  const Directory({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Shelters and stories')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
            for (final s in store.shelters)
              Card(child: ListTile(title: Text('${s['Name']} · ${s['City']}'), subtitle: Text('${s['About']}\n${s['state']}'))),
            OutlinedButton(
              onPressed: () => open(context, SimpleForm('Register a shelter', const ['Name', 'City', 'About'], (d) => store.addShelter(d))),
              child: const Tx('Register a shelter'),
            ),
            Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Tx('Adoption stories', style: title)),
            for (final s in store.stories.reversed) Card(child: ListTile(title: Text(s['Title']!), subtitle: Text(s['Your story']!))),
            OutlinedButton(
              onPressed: () => open(context, SimpleForm('Share a story', const ['Title', 'Your story'], (d) => store.addStory(d))),
              child: const Tx('Share your story'),
            ),
          ]),
        ),
      );
}

class Admin extends StatelessWidget {
  const Admin({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Admin (demo mode)')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
            for (final m in {
              'Pets available': store.pets.where(store.available).length,
              'Applications': store.applied.length,
              'Completed adoptions': store.status.values.where((v) => v == 'Completed').length,
              'Open reports': store.reports.where((r) => r['closed'] == null).length,
              'Foster and volunteer requests': store.interests.length,
            }.entries)
              ListTile(title: Text(m.key), trailing: Text('${m.value}', style: title)),
            const Divider(),
            for (final id in store.interests)
              ListTile(
                title: Text(openings[id] ?? id),
                subtitle: Text(store.decisions[id] ?? 'Pending'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Approve', icon: const Icon(Icons.check), onPressed: () => store.decide(id, 'Approved')),
                  IconButton(tooltip: 'Decline', icon: const Icon(Icons.close), onPressed: () => store.decide(id, 'Declined')),
                ]),
              ),
            const Divider(),
            for (final s in store.shelters)
              ListTile(
                title: Text(s['Name']!),
                subtitle: Text(s['state']!),
                trailing: TextButton(onPressed: () => store.toggleVerified(s), child: Text(s['state'] == 'Verified' ? 'Revoke' : 'Verify')),
              ),
            const Divider(),
            for (final r in store.reports)
              ListTile(
                title: Text('${r['kind']}: ${r['details']}'),
                trailing: IconButton(tooltip: 'Remove report', icon: const Icon(Icons.delete_outline), onPressed: () => store.removeReport(r)),
              ),
          ]),
        ),
      );
}
