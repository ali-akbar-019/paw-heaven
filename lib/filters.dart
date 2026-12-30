import 'lang.dart';
import 'package:flutter/material.dart';
import 'data.dart';

class Filters {
  final on = <String>{};
  static final options = <String, bool Function(Pet)>{
    'Small': (p) => p.size == 'Small',
    'Medium': (p) => p.size == 'Medium',
    'Large': (p) => p.size == 'Large',
    'Baby': (p) => p.age == 'Baby',
    'Young': (p) => p.age == 'Young',
    'Adult': (p) => p.age == 'Adult',
    'Senior': (p) => p.age == 'Senior',
    'Vaccinated': (p) => p.vaccinated == true,
    'Kid-friendly': (p) => p.kids == true,
    'Apartment suitable': (p) => p.flat,
  };
  static const groups = [['Small', 'Medium', 'Large'], ['Baby', 'Young', 'Adult', 'Senior']];

  /// Choices within size or age widen the result; all other filters narrow it.
  bool allows(Pet p) {
    for (final g in groups) {
      final picked = g.where(on.contains);
      if (picked.isNotEmpty && !picked.any((k) => options[k]!(p))) return false;
    }
    return on.where((k) => !groups.any((g) => g.contains(k))).every((k) => options[k]!(p));
  }
}

Future<void> showFilters(BuildContext context, Filters f, VoidCallback changed) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, set) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              Wrap(spacing: 8, children: [
                for (final k in Filters.options.keys)
                  FilterChip(label: Text(k), selected: f.on.contains(k), onSelected: (v) {
                    set(() => v ? f.on.add(k) : f.on.remove(k));
                    changed();
                  }),
              ]),
              TextButton(onPressed: () { set(f.on.clear); changed(); }, child: const Tx('Reset')),
            ]),
          ),
        ),
      ),
    );

class Compare extends StatelessWidget {
  const Compare(this.pets, {super.key});
  final List<Pet> pets;
  @override
  Widget build(BuildContext context) {
    String known(bool? v) => v == null ? 'Not known' : (v ? 'Yes' : 'No');
    final rows = <String, String Function(Pet)>{
      'Age': (p) => p.age,
      'Size': (p) => p.size,
      'Energy': (p) => ['Calm', 'Moderate', 'Active'][p.energy],
      'Vaccinated': (p) => known(p.vaccinated),
      'Children': (p) => known(p.kids),
      'Other pets': (p) => known(p.pets),
      'Apartment': (p) => known(p.flat),
    };
    return Scaffold(
      appBar: AppBar(title: const Tx('Compare')),
      body: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [const DataColumn(label: Text('')), for (final p in pets) DataColumn(label: Text(p.name))],
            rows: [
              for (final r in rows.entries)
                DataRow(cells: [DataCell(Text(r.key)), for (final p in pets) DataCell(Text(r.value(p)))]),
            ],
          ),
        ),
      ),
    );
  }
}
