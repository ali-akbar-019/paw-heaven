import 'lang.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

const recordTypes = ['Vaccination', 'Deworming', 'Medication', 'Vet visit', 'Weight', 'Note'];
String day(String iso) => iso.split('T').first;

String dueText(String iso) {
  final d = DateTime.parse(iso), n = DateTime.now();
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  return days < 0 ? 'Overdue since ${day(iso)}' : days == 0 ? 'Due today' : 'Due in $days days (${day(iso)})';
}

class MyPets extends StatelessWidget {
  const MyPets({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('My adopted pets')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final mine = store.pets.where((p) => store.status[p.id] == 'Completed').toList();
            if (mine.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(32), child: Tx('No adopted pets yet. A pet appears here once its adoption is completed.')));
            return ListView(padding: const EdgeInsets.all(16), children: [
              for (final p in mine)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.pets),
                    title: Text(p.name),
                    subtitle: const Tx('Health records and reminders'),
                    onTap: () => open(context, Health(p)),
                  ),
                ),
            ]);
          },
        ),
      );
}

class Health extends StatelessWidget {
  const Health(this.p, {super.key});
  final Pet p;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text("${p.name}'s health")),
        floatingActionButton: FloatingActionButton(onPressed: () => open(context, AddRecord(p.id)), tooltip: 'Add record', child: const Icon(Icons.add)),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final list = store.records.where((r) => r['pet'] == p.id).toList().reversed.toList();
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Tx('Entered by you, not verified by a vet. Reminders show here only; the phone will not notify you.'),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Tx('No records yet.')),
              for (final r in list)
                Card(
                  child: ListTile(
                    title: Text('${r['type']} · ${day(r['date']!)}'),
                    subtitle: Text('${r['note']}${r['due'] == null ? '' : '\n${dueText(r['due']!)}'}'),
                    trailing: r['due'] == null ? null : TextButton(onPressed: () => store.clearDue(r), child: const Tx('Done')),
                  ),
                ),
            ]);
          },
        ),
      );
}

class AddRecord extends StatefulWidget {
  const AddRecord(this.petId, {super.key});
  final String petId;
  @override
  State<AddRecord> createState() => _AddRecordState();
}

class _AddRecordState extends State<AddRecord> {
  final note = TextEditingController();
  String type = recordTypes.first;
  DateTime? due;
  @override
  void dispose() { note.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Add record')),
        body: ListView(padding: const EdgeInsets.all(22), children: [
          DropdownButton<String>(
            value: type,
            isExpanded: true,
            items: [for (final t in recordTypes) DropdownMenuItem(value: t, child: Text(t))],
            onChanged: (v) => setState(() => type = v!),
          ),
          TextField(controller: note, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Details')),
          TextButton(
            onPressed: () async {
              final now = DateTime.now();
              final d = await showDatePicker(context: context, initialDate: due ?? now, firstDate: now, lastDate: now.add(const Duration(days: 730)));
              if (d != null && mounted) setState(() => due = d);
            },
            child: Text(due == null ? 'Set next due date (optional)' : 'Next due ${day(due!.toIso8601String())}'),
          ),
          FilledButton(
            onPressed: note.text.trim().isEmpty
                ? null
                : () {
                    store.addRecord({'pet': widget.petId, 'type': type, 'note': note.text.trim(), 'date': DateTime.now().toIso8601String(), if (due != null) 'due': due!.toIso8601String()});
                    Navigator.pop(context);
                  },
            child: const Tx('Save record'),
          ),
        ]),
      );
}
