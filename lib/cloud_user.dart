import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'data.dart';

FirebaseFirestore get _db => FirebaseFirestore.instance;
final _subs = <StreamSubscription>[];

void _log(Object e) => debugPrint('Not synced: $e');

void shareUserData() {
  var ready = false;
  var last = '';
  void push() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!ready || uid == null) return;
    final data = {'saved': store.saved.toList(), 'records': store.records, 'answers': store.answers?.toJson(), 'profile': store.user};
    final next = jsonEncode(data);
    if (next == last) return;
    last = next;
    _db.collection('users').doc(uid).set(data).catchError(_log);
  }

  store.onCommit = push;
  store.onShare = (name, id, data) => _db.collection(name).doc(id).set({...data}).catchError(_log);
  store.onRemove = (name, id) => _db.collection(name).doc(id).delete().catchError(_log);

  store.onInterest = (opening, wanted) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final doc = _db.collection('requests').doc('${uid}_$opening');
    (wanted ? doc.set({'uid': uid, 'opening': opening, 'name': store.user?['name'] ?? '', 'state': 'Pending'}) : doc.delete()).catchError(_log);
  };
  FirebaseAuth.instance.authStateChanges().listen((u) async {
    ready = false;
    last = '';
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    if (u == null) return;
    for (final name in ['reports', 'stories', 'shelters']) {
      _subs.add(_db.collection(name).snapshots().listen(
          (s) => store.syncShared(name, [for (final d in s.docs) Map<String, String>.from(d.data())]), onError: _log));
    }
    _subs.add(_db.collection('requests').where('uid', isEqualTo: u.uid).snapshots().listen(
        (s) => store.syncRequests([for (final d in s.docs) d.data()]), onError: _log));
    try {
      final doc = (await _db.collection('users').doc(u.uid).get()).data();
      if (doc != null) store.restorePrivate(doc);
      ready = true;
      push();
    } catch (e) {
      _log(e);
    }
  });
}
