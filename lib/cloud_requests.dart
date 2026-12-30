import 'ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'community.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;

/// Books a visit only if no other application holds that time.
Future<bool> bookSlot(DocumentReference<Object?> application, String slot) => _db.runTransaction((t) async {
      final ref = _db.collection('slots').doc(slot.replaceAll('/', '-'));
      final held = (await t.get(ref)).data();
      if (held != null && held['application'] != application.id) return false;
      t.set(ref, {'application': application.id});
      t.update(application, {'visit': slot});
      return true;
    });

class CloudRequests extends StatelessWidget {
  const CloudRequests({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _db.collection('requests').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Text('Staff account required to see requests.');
          return Column(children: [
            for (final d in snap.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[])
              ListTile(
                title: Text(openings[d['opening']] ?? 'Request'),
                subtitle: Text('${d['name']} · ${d['state']}'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(tooltip: 'Approve', icon: const Icon(Icons.check), onPressed: () => d.reference.update({'state': 'Approved'})),
                  IconButton(tooltip: 'Decline', icon: const Icon(Icons.close), onPressed: () async { if (await confirm(context, 'Decline this request?')) d.reference.update({'state': 'Declined'}); }),
                ]),
              ),
          ]);
        },
      );
}
