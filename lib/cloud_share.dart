import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'data.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<Map<String, dynamic>> get chatDocs => _db.collection('chats');

/// Pet listings are public to read; only staff can write them.
void sharePets() {
  store.onPetChanged = (id) {
    _db.collection('pets').doc(id)
        .set({...store.pet(id).toJson(), 'hidden': store.hidden.contains(id), 'photo': store.photos[id]}, SetOptions(merge: true))
        .catchError((Object e) => debugPrint('Listing not shared: $e'));
  };
  _db.collection('pets').snapshots().listen((s) => store.syncPets([for (final d in s.docs) d.data()]));
}

Future<void> postMessage(String uid, String petId, String from, String text) => chatDocs.doc('${uid}_$petId').set({
      'uid': uid,
      'petId': petId,
      'messages': FieldValue.arrayUnion([{'from': from, 'text': text, 'at': DateTime.now().toIso8601String()}]),
    }, SetOptions(merge: true));

List<String> lines(Map<String, dynamic> chat) => [for (final m in chat['messages'] as List) '${m['from']}:${m['text']}'];

class CloudThreads extends StatelessWidget {
  const CloudThreads({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: chatDocs.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('Staff account required.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return ListView(children: [
            for (final d in snap.data!.docs)
              ListTile(
                title: Text(store.pets.where((p) => p.id == d['petId']).map((p) => p.name).firstOrNull ?? 'Pet'),
                subtitle: Text(lines(d.data()).last.substring(2), maxLines: 1),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StaffChat(d['uid'], d['petId']))),
              ),
          ]);
        },
      );
}

class StaffChat extends StatefulWidget {
  const StaffChat(this.uid, this.petId, {super.key});
  final String uid, petId;
  @override
  State<StaffChat> createState() => _StaffChatState();
}

class _StaffChatState extends State<StaffChat> {
  final input = TextEditingController();
  @override
  void dispose() { input.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Reply as shelter')),
        body: Column(children: [
          Expanded(
            child: StreamBuilder(
              stream: chatDocs.doc('${widget.uid}_${widget.petId}').snapshots(),
              builder: (context, snap) => ListView(padding: const EdgeInsets.all(16), children: [
                if (snap.data?.data() != null)
                  for (final m in lines(snap.data!.data()!))
                    Align(
                      alignment: m.startsWith('s') ? Alignment.centerRight : Alignment.centerLeft,
                      child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(m.substring(2)))),
                    ),
              ]),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                controller: input,
                decoration: const InputDecoration(hintText: 'Reply, then press send'),
                textInputAction: TextInputAction.send,
                onSubmitted: (v) {
                  if (v.trim().isEmpty) return;
                  postMessage(widget.uid, widget.petId, 's', v.trim());
                  input.clear();
                },
              ),
            ),
          ),
        ]),
      );
}
