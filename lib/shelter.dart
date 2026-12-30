import 'lang.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'data.dart';
import 'screens.dart';
import 'messages.dart';

class Shelter extends StatelessWidget {
  const Shelter({super.key});

  Future<void> book(BuildContext context, String id) async {
    final now = DateTime.now();
    final day = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 60)), initialDate: now.add(const Duration(days: 1)));
    if (day == null || !context.mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 11, minute: 0));
    if (t == null || !context.mounted) return;
    final slot = '${day.day}/${day.month}/${day.year} at ${t.hour}:${t.minute.toString().padLeft(2, '0')}';
    if (!store.book(id, slot)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Tx('That time is already booked.')));
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(title: const Tx('Shelter (demo mode)'), bottom: const TabBar(tabs: [Tab(text: 'Applications'), Tab(text: 'Listings'), Tab(text: 'Messages')])),
          floatingActionButton: FloatingActionButton(onPressed: () => open(context, const PetForm()), tooltip: 'Add pet', child: const Icon(Icons.add)),
          body: ListenableBuilder(
            listenable: store,
            builder: (context, _) => TabBarView(children: [
              ListView(padding: const EdgeInsets.all(16), children: [
                if (store.applied.isEmpty) const Tx('No applications yet.'),
                for (final e in store.applied.entries)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${store.pet(e.key).name} · ${store.statusOf(e.key)}', style: Theme.of(context).textTheme.titleMedium),
                        Text('${store.user?['name'] ?? 'Applicant'}: ${e.value}'),
                        if (store.visits[e.key] != null) Text('Visit: ${store.visits[e.key]}'),
                        Wrap(spacing: 8, children: [
                          if (store.nextStatus(e.key) != null)
                            FilledButton.tonal(onPressed: () => store.setStatus(e.key, store.nextStatus(e.key)!), child: Text('Mark ${store.nextStatus(e.key)}')),
                          if (!store.closed(e.key)) ...[
                            TextButton(onPressed: () => book(context, e.key), child: const Tx('Book visit')),
                            TextButton(onPressed: () => store.setStatus(e.key, 'Rejected'), child: const Tx('Reject')),
                          ],
                        ]),
                      ]),
                    ),
                  ),
              ]),
              ListView(children: [
                for (final p in store.pets)
                  ListTile(
                    title: Text(p.name),
                    subtitle: Text(store.available(p) ? 'Available' : 'Unavailable'),
                    onTap: () => open(context, PetForm(pet: p)),
                    trailing: Switch(value: !store.hidden.contains(p.id), onChanged: (_) => store.toggleHidden(p.id)),
                  ),
              ]),
              ListView(children: threads(context, true)),
            ]),
          ),
        ),
      );
}

class PetForm extends StatefulWidget {
  const PetForm({super.key, this.pet});
  final Pet? pet;
  @override
  State<PetForm> createState() => _PetFormState();
}

class _PetFormState extends State<PetForm> {
  final form = GlobalKey<FormState>();
  String? photo;
  late String shelter = store.links[widget.pet?.id] ?? 'Unassigned';
  late final Map<String, dynamic> d = widget.pet?.toJson() ??
      {'id': DateTime.now().millisecondsSinceEpoch.toString(), 'species': 'Dog', 'age': 'Adult', 'size': 'Medium', 'energy': 1, 'flat': false};

  Widget text(String key, String label) => TextFormField(
        initialValue: d[key],
        decoration: InputDecoration(labelText: label),
        validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
        onSaved: (v) => d[key] = v!.trim(),
      );

  Widget pick<T>(String key, String label, Map<T, String> choices) => ListTile(
        title: Text(label),
        trailing: DropdownButton<T>(
          value: d[key] as T,
          items: [for (final c in choices.entries) DropdownMenuItem(value: c.key, child: Text(c.value))],
          onChanged: (v) => setState(() => d[key] = v),
        ),
      );

  Map<String, String> same(List<String> l) => {for (final x in l) x: x};
  static const known = <bool?, String>{null: 'Not known', true: 'Yes', false: 'No'};

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.pet == null ? 'Add pet' : 'Edit pet')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.photo),
                label: Text(photo == null ? 'Choose photo' : 'Photo selected'),
                onPressed: () async {
                  final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 70);
                  if (file == null) return;
                  final bytes = await file.readAsBytes();
                  if (mounted) setState(() => photo = base64Encode(bytes));
                },
              ),
              text('name', 'Name'),
              text('breed', 'Breed'),
              text('city', 'City'),
              text('story', 'About'),
              DropdownButton<String>(
                value: shelter,
                isExpanded: true,
                items: [for (final n in {'Unassigned', shelter, for (final s in store.shelters) s['Name']!}) DropdownMenuItem(value: n, child: Text(n))],
                onChanged: (v) => setState(() => shelter = v!),
              ),
              pick<String>('species', 'Species', same(['Dog', 'Cat', 'Rabbit', 'Bird', 'Other'])),
              pick<String>('age', 'Age', same(['Baby', 'Young', 'Adult', 'Senior'])),
              pick<String>('size', 'Size', same(['Small', 'Medium', 'Large'])),
              pick<int>('energy', 'Energy', {0: 'Calm', 1: 'Moderate', 2: 'Active'}),
              pick<bool?>('kids', 'Good with children', known),
              pick<bool?>('pets', 'Good with pets', known),
              pick<bool?>('vaccinated', 'Vaccinated', known),
              pick<bool>('flat', 'Apartment suitable', {true: 'Yes', false: 'No'}),
              FilledButton(
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  form.currentState!.save();
                  store.savePet(Pet.fromJson(d));
                  if (photo != null) store.setPhoto(d['id'], photo!);
                  if (shelter != 'Unassigned' || store.links.containsKey(d['id'])) store.link(d['id'], shelter);
                  Navigator.pop(context);
                },
                child: const Tx('Save listing'),
              ),
            ]),
          ),
        ),
      );
}
