import 'lang.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'data.dart';
import 'filters.dart';
import 'main.dart';
import 'screens.dart';

String _icon(String id) {
  final kind = store.pets.where((p) => p.id == id).map((p) => p.species.toLowerCase()).firstOrNull;
  return const ['cat', 'rabbit', 'bird'].contains(kind) ? kind! : 'dog';
}

class PetAvatar extends StatelessWidget {
  const PetAvatar(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context) {
    final photo = store.photos[id];
    return CircleAvatar(
      radius: 26,
      backgroundColor: sand,
      backgroundImage: photo != null
          ? MemoryImage(base64Decode(photo))
          : AssetImage('assets/icons/${_icon(id)}.png') as ImageProvider,
    );
  }
}

Future<void> pickAndCompare(BuildContext context, List<Pet> saved) async {
  final chosen = <Pet>{};
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: const Tx('Choose 2 or 3 pets'),
        content: Wrap(spacing: 8, children: [
          for (final p in saved)
            FilterChip(
              label: Text(p.name),
              selected: chosen.contains(p),
              onSelected: (v) => set(() {
                if (!v) {
                  chosen.remove(p);
                } else if (chosen.length < 3) {
                  chosen.add(p);
                }
              }),
            ),
        ]),
        actions: [TextButton(onPressed: chosen.length < 2 ? null : () => Navigator.pop(c, true), child: const Tx('Compare'))],
      ),
    ),
  );
  if (ok == true && context.mounted) open(context, Compare(chosen.toList()));
}

/// Demo gate only. A PIN inside the app is not real access control.
Future<void> staffOnly(BuildContext context, Widget page) async {
  var pin = '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Tx('Staff PIN (demo: 2468)'),
      content: TextField(obscureText: true, keyboardType: TextInputType.number, onChanged: (v) => pin = v),
      actions: [TextButton(onPressed: () => Navigator.pop(c, pin == '2468'), child: const Tx('Enter'))],
    ),
  );
  if (ok == true && context.mounted) open(context, page);
}
