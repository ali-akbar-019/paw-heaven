import 'ui.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'cloud_share.dart';
import 'cloud_user.dart';
import 'cloud_requests.dart';
import 'firebase_options.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;
CollectionReference<Map<String, dynamic>> get _apps => _db.collection('applications');
StreamSubscription? _mine, _chats;

Future<void> startCloud() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  store.onApply = (id, reason) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _apps.doc('${uid}_$id').set({'uid': uid, 'petId': id, 'petName': store.pet(id).name, 'name': store.user?['name'] ?? '', 'reason': reason, 'status': 'Submitted', 'visit': null});
  };
  store.onWithdraw = (id) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) _apps.doc('${uid}_$id').delete();
  };
  sharePets();
  shareUserData();
  store.onSend = (id, text) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) postMessage(uid, id, 'a', text);
  };
  FirebaseAuth.instance.authStateChanges().listen((u) {
    _mine?.cancel();
    _chats?.cancel();
    if (u == null) return;
    _mine = _apps.where('uid', isEqualTo: u.uid).snapshots().listen(
        (s) => store.syncApplications([for (final d in s.docs) d.data()]));
    _chats = chatDocs.where('uid', isEqualTo: u.uid).snapshots().listen(
        (s) => store.syncChats({for (final d in s.docs) d.data()['petId'] as String: lines(d.data())}));
  });
}

/// Signs in, or creates the account if it is new. Returns an error message or null.
Future<String?> cloudSignIn(String email, String password) async {
  final auth = FirebaseAuth.instance;
  try {
    await auth.signInWithEmailAndPassword(email: email, password: password);
    return null;
  } on FirebaseAuthException catch (e) {
    if (e.code != 'invalid-credential' && e.code != 'user-not-found') return e.message;
  }
  try {
    await auth.createUserWithEmailAndPassword(email: email, password: password);
    return null;
  } on FirebaseAuthException catch (e) {
    return e.code == 'email-already-in-use' ? 'Wrong password.' : e.message;
  }
}

Future<void> cloudSignOut() => FirebaseAuth.instance.signOut();

Future<void> cloudDelete() async {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return;
  for (final d in (await _apps.where('uid', isEqualTo: u.uid).get()).docs) {
    await d.reference.delete();
  }
  for (final d in (await chatDocs.where('uid', isEqualTo: u.uid).get()).docs) {
    await d.reference.delete();
  }
  await _db.collection('users').doc(u.uid).delete();
  for (final d in (await _db.collection('requests').where('uid', isEqualTo: u.uid).get()).docs) {
    await d.reference.delete();
  }
  await u.delete();
}

/// Applications from every phone. Firestore rules allow this for staff only.
class CloudInbox extends StatelessWidget {
  const CloudInbox({super.key});
  static const next = {'Submitted': 'Under review', 'Under review': 'Shortlisted', 'Shortlisted': 'Approved', 'Approved': 'Completed'};

  Future<void> visit(BuildContext context, DocumentReference doc) async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 60)));
    if (d == null || !context.mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 11, minute: 0));
    if (t == null) return;
    final ok = await bookSlot(doc, '${d.day}/${d.month}/${d.year} at ${t.hour}:${t.minute.toString().padLeft(2, '0')}');
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That time is already booked.')));
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _apps.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) return const Center(child: Text('Sign in with a staff account to see applications.'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          if (snap.data!.docs.isEmpty) return const Center(child: Text('No applications yet.'));
          return ListView(children: [
            for (final doc in snap.data!.docs)
              Card(
                child: ListTile(
                  title: Text('${doc['petName']} · ${doc['status']}'),
                  subtitle: Text('${doc['name']}: ${doc['reason']}${doc['visit'] == null ? '' : '\nVisit: ${doc['visit']}'}'),
                  trailing: next[doc['status']] == null
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'Rejected' && !await confirm(context, 'Reject this application?')) return;
                            if (!context.mounted) return;
                            if (v == 'visit') {
                              visit(context, doc.reference);
                              return;
                            }
                            doc.reference.update({'status': v});
                            final String pet = doc['petId'];
                            if (v == 'Completed' && !store.hidden.contains(pet)) store.toggleHidden(pet);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: next[doc['status']]!, child: Text('Mark ${next[doc['status']]}')),
                            const PopupMenuItem(value: 'visit', child: Text('Book visit')),
                            const PopupMenuItem(value: 'Rejected', child: Text('Reject')),
                          ],
                        ),
                ),
              ),
          ]);
        },
      );
}
