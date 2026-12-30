import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Pet {
  const Pet(this.id, this.name, this.species, this.breed, this.age, this.size, this.city, this.energy,
      {this.kids, this.pets, this.flat = true, this.vaccinated, required this.story});
  final String id, name, species, breed, age, size, city, story;
  final int energy; // 0 calm, 1 moderate, 2 active
  final bool? kids, pets, vaccinated; // null = not known
  final bool flat;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'species': species, 'breed': breed, 'age': age, 'size': size, 'city': city, 'energy': energy, 'kids': kids, 'pets': pets, 'flat': flat, 'vaccinated': vaccinated, 'story': story};
  static Pet fromJson(Map<String, dynamic> j) => Pet(j['id'], j['name'], j['species'], j['breed'], j['age'], j['size'], j['city'], j['energy'],
      kids: j['kids'], pets: j['pets'], flat: j['flat'], vaccinated: j['vaccinated'], story: j['story']);
}

const demoPets = [
  Pet('1', 'Bruno', 'Dog', 'Mixed breed', 'Adult', 'Large', 'Islamabad', 2, kids: true, pets: true, flat: false, vaccinated: true, story: 'Loves long walks and learns quickly.'),
  Pet('2', 'Mishti', 'Cat', 'Domestic shorthair', 'Young', 'Small', 'Rawalpindi', 1, kids: true, vaccinated: true, story: 'Curious, gentle and fond of windows.'),
  Pet('3', 'Simba', 'Cat', 'Persian mix', 'Senior', 'Medium', 'Lahore', 0, kids: false, pets: false, story: 'Prefers a quiet home and slow afternoons.'),
  Pet('4', 'Coco', 'Rabbit', 'Lop', 'Young', 'Small', 'Islamabad', 1, pets: false, vaccinated: false, story: 'Shy at first, then very social.'),
  Pet('5', 'Laila', 'Dog', 'Mixed breed', 'Baby', 'Medium', 'Karachi', 2, kids: true, pets: true, story: 'A playful puppy who needs training.'),
  Pet('7', 'Noor', 'Cat', 'Domestic shorthair', 'Adult', 'Medium', 'Islamabad', 0, kids: true, pets: true, vaccinated: true, story: 'A relaxed lap cat who likes company.'),
  Pet('8', 'Rocky', 'Dog', 'Mixed breed', 'Senior', 'Medium', 'Rawalpindi', 0, kids: true, vaccinated: true, story: 'Steady, gentle and happy with short walks.'),
  Pet('9', 'Pari', 'Rabbit', 'Mixed breed', 'Baby', 'Small', 'Lahore', 1, story: 'Small, watchful and fond of leafy greens.'),
  Pet('10', 'Tiger', 'Cat', 'Tabby', 'Young', 'Medium', 'Karachi', 2, pets: true, vaccinated: true, story: 'Climbs everything and naps afterwards.'),
  Pet('6', 'Kiwi', 'Bird', 'Budgie', 'Adult', 'Small', 'Lahore', 1, kids: true, story: 'Chatty in the mornings.'),
];

class Answers {
  bool flat = true, kids = false, otherPets = false, experienced = false, longHours = false, lowBudget = false;
  int energy = 1;
  Map<String, dynamic> toJson() => {'flat': flat, 'kids': kids, 'otherPets': otherPets, 'experienced': experienced, 'longHours': longHours, 'lowBudget': lowBudget, 'energy': energy};
  static Answers fromJson(Map<String, dynamic> j) => Answers()
    ..flat = j['flat'] ..kids = j['kids'] ..otherPets = j['otherPets'] ..experienced = j['experienced']
    ..longHours = j['longHours'] ..lowBudget = j['lowBudget'] ..energy = j['energy'];
}

/// Hard problems are reported separately, so a high score never hides them.
({int score, List<String> blockers}) match(Pet p, Answers a) {
  final blockers = [
    if (a.flat && !p.flat) 'Not suited to apartments',
    if (a.kids && p.kids != true) p.kids == false ? 'Not suited to children' : 'Not yet assessed with children',
    if (a.otherPets && p.pets != true) p.pets == false ? 'Should be the only pet' : 'Not yet assessed with other pets',
  ];
  var s = 0;
  if (!a.flat || p.flat) s += 20;
  s += 20 - (a.energy - p.energy).abs() * 10;
  s += a.longHours ? (p.energy == 0 ? 15 : 5) : 15;
  if ((!a.kids || p.kids == true) && (!a.otherPets || p.pets == true)) s += 15;
  s += a.experienced || p.age != 'Baby' ? 10 : 4;
  s += a.flat && p.size == 'Large' ? 3 : 10;
  s += p.age == 'Senior' && !a.experienced ? 2 : 5;
  s += a.lowBudget && p.size == 'Large' ? 1 : 5;
  return (score: s, blockers: blockers);
}

class Store extends ChangeNotifier {
  late SharedPreferences _prefs;
  final saved = <String>{};
  final applied = <String, String>{}; // pet id -> applicant's reason
  Answers? answers;
  final pets = List<Pet>.of(demoPets);
  final status = <String, String>{}, visits = <String, String>{};
  final hidden = <String>{}, interests = <String>{};
  final notices = <String>[];
  final shelters = <Map<String, String>>[
    {'Name': 'Sunny Paws (demo)', 'City': 'Islamabad', 'About': 'Fictional shelter for dogs and cats.', 'state': 'Verified'},
    {'Name': 'Little Tails (demo)', 'City': 'Lahore', 'About': 'Fictional small animal rescue.', 'state': 'Pending verification'},
  ];
  final stories = <Map<String, String>>[
    {'Title': 'Momo finds a window (demo)', 'Your story': 'A sample story about a shy cat settling into a new home.'},
  ];
  void addShelter(Map<String, String> m) { final x = {...m, 'state': 'Pending verification'}; shelters.add(x); _commit(); _share('shelters', x, x['Name']!.replaceAll('/', '-')); }
  void toggleVerified(Map<String, String> m) { m['state'] = m['state'] == 'Verified' ? 'Pending verification' : 'Verified'; _commit(); _share('shelters', m, m['Name']!.replaceAll('/', '-')); }
  void addStory(Map<String, String> m) { final x = {...m, 'id': _newId()}; stories.add(x); _commit(); _share('stories', x); }
  void removeReport(Map<String, String> r) { reports.remove(r); _commit(); if (r['id'] != null) onRemove?.call('reports', r['id']!); }
  void _restore(String key, List<Map<String, String>> list) {
    final raw = _prefs.getString(key);
    if (raw != null) {
      list..clear()..addAll([for (final m in jsonDecode(raw)) Map<String, String>.from(m)]);
    }
  }
  bool dark = false, alerts = true, urdu = false;
  final links = <String, String>{'1': 'Sunny Paws (demo)', '4': 'Sunny Paws (demo)', '3': 'Little Tails (demo)', '6': 'Little Tails (demo)'};
  final decisions = <String, String>{}, photos = <String, String>{};
  void setPhoto(String id, String base64) { photos[id] = base64; _commit(); onPetChanged?.call(id); }
  bool passwordOk(String email, String hash) =>
      user != null || _profile?['email'] != email || _profile?['hash'] == null || _profile?['hash'] == hash;
  void link(String pet, String shelter) { links[pet] = shelter; _commit(); }
  void decide(String id, String v) { decisions[id] = v; _commit(); }
  void _notice(String id, String text) { if (alerts) notices.add('${pet(id).name}: $text'); }
  void clearNotices() { notices.clear(); _commit(); }
  void setting({bool? dark, bool? alerts, bool? urdu}) {
    this.urdu = urdu ?? this.urdu;
    this.dark = dark ?? this.dark;
    this.alerts = alerts ?? this.alerts;
    _commit();
  }
  final chats = <String, List<String>>{};
  final reports = <Map<String, String>>[
    {'kind': 'Lost pet', 'details': 'Brown cat with a blue collar (demo)', 'place': 'G-9, Islamabad', 'contact': 'Demo contact'},
  ];
  void send(String id, String m) {
    (chats[id] ??= []).add(m);
    _commit();
    onSend?.call(id, m.substring(2));
  }
  void addReport(Map<String, String> r) { final m = {...r, 'id': _newId()}; reports.add(m); _commit(); _share('reports', m); }
  void closeReport(Map<String, String> r) { r['closed'] = 'yes'; _commit(); _share('reports', r); }
  void toggleInterest(String id) { if (!interests.remove(id)) interests.add(id); decisions.remove(id); _commit(); onInterest?.call(id, interests.contains(id)); }
  final records = <Map<String, String>>[];
  void addRecord(Map<String, String> r) { records.add(r); _commit(); }
  void clearDue(Map<String, String> r) { r.remove('due'); _commit(); }

  Pet pet(String id) => pets.firstWhere((p) => p.id == id);
  String statusOf(String id) => status[id] ?? 'Submitted';
  bool closed(String id) => const ['Rejected', 'Completed'].contains(statusOf(id));
  bool available(Pet p) => !hidden.contains(p.id) && status[p.id] != 'Completed';
  String? nextStatus(String id) => const {'Submitted': 'Under review', 'Under review': 'Shortlisted', 'Shortlisted': 'Approved', 'Approved': 'Completed'}[statusOf(id)];
  void setStatus(String id, String v) {
    status[id] = v;
    _notice(id, 'application is now $v');
    if (closed(id)) visits.remove(id);
    _commit();
  }
  bool book(String id, String slot) {
    if (visits.entries.any((e) => e.key != id && e.value == slot)) return false;
    visits[id] = slot;
    _notice(id, 'visit booked for $slot');
    _commit();
    return true;
  }
  void toggleHidden(String id) { if (!hidden.remove(id)) hidden.add(id); _commit(); onPetChanged?.call(id); }
  void savePet(Pet p) {
    final i = pets.indexWhere((x) => x.id == p.id);
    i < 0 ? pets.add(p) : pets[i] = p;
    _commit();
    onPetChanged?.call(p.id);
  }
  bool onboarded = false;
  void Function(String id, String reason)? onApply;
  void Function(String id)? onWithdraw, onPetChanged;
  void Function(String id, String text)? onSend;
  VoidCallback? onCommit;
  void Function(String name, String id, Map<String, String> data)? onShare;
  void Function(String name, String id)? onRemove;
  void Function(String opening, bool wanted)? onInterest;
  void syncRequests(List<Map<String, dynamic>> docs) {
    interests.clear(); decisions.clear();
    for (final r in docs) {
      interests.add(r['opening']);
      if (r['state'] != 'Pending') decisions[r['opening']] = r['state'];
    }
    _commit();
  }
  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();
  void _share(String name, Map<String, String> m, [String? id]) {
    final key = id ?? m['id'];
    if (key != null) onShare?.call(name, key, m);
  }
  void restorePrivate(Map<String, dynamic> j) {
    saved.addAll(List<String>.from(j['saved'] ?? []));
    records..clear()..addAll([for (final r in j['records'] ?? []) Map<String, String>.from(r)]);
    if (j['answers'] != null) answers = Answers.fromJson(Map<String, dynamic>.from(j['answers']));
    _commit();
  }
  void syncShared(String name, List<Map<String, String>> docs) {
    final list = name == 'reports' ? reports : name == 'stories' ? stories : shelters;
    final key = name == 'shelters' ? 'Name' : 'id';
    final incoming = {for (final m in docs) m[key]};
    list.removeWhere((m) => m[key] != null && (name == 'reports' ? m['id'] != null : incoming.contains(m[key])));
    list.addAll(docs);
    _commit();
  }
  void syncPets(List<Map<String, dynamic>> docs) {
    for (final j in docs) {
      final p = Pet.fromJson(j);
      final i = pets.indexWhere((x) => x.id == p.id);
      i < 0 ? pets.add(p) : pets[i] = p;
      j['hidden'] == true ? hidden.add(p.id) : hidden.remove(p.id);
      if (j['photo'] != null) photos[p.id] = j['photo'];
    }
    _commit();
  }
  void syncChats(Map<String, List<String>> incoming) {
    for (final e in incoming.entries) {
      final old = chats[e.key]?.length ?? 0;
      if (e.value.length > old && e.value.last.startsWith('s:') && pets.any((p) => p.id == e.key)) {
        _notice(e.key, 'new message from the shelter');
      }
    }
    chats..clear()..addAll(incoming);
    _commit();
  }
  void syncApplications(List<Map<String, dynamic>> docs) {
    final before = Map.of(status);
    applied.clear(); status.clear(); visits.clear();
    for (final a in docs) {
      final String id = a['petId'];
      if (!pets.any((p) => p.id == id)) continue;
      applied[id] = a['reason'];
      status[id] = a['status'];
      if (a['visit'] != null) visits[id] = a['visit'];
      if (before[id] != null && before[id] != status[id]) _notice(id, 'application is now ${status[id]}');
    }
    _commit();
  }
  Map<String, String>? user, _profile;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    saved.addAll(_prefs.getStringList('saved') ?? []);
    applied.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('applied') ?? '{}')));
    final a = _prefs.getString('answers');
    if (a != null) answers = Answers.fromJson(jsonDecode(a));
    onboarded = _prefs.getBool('onboarded') ?? false;
    status.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('status') ?? '{}')));
    visits.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('visits') ?? '{}')));
    hidden.addAll(_prefs.getStringList('hidden') ?? []);
    _restore('shelters', shelters);
    _restore('stories', stories);
    notices.addAll(_prefs.getStringList('notices') ?? []);
    dark = _prefs.getBool('dark') ?? false;
    urdu = _prefs.getBool('urdu') ?? false;
    photos.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('photos') ?? '{}')));
    links.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('links') ?? '{}')));
    decisions.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('decisions') ?? '{}')));
    alerts = _prefs.getBool('alerts') ?? true;
    interests.addAll(_prefs.getStringList('interests') ?? []);
    (jsonDecode(_prefs.getString('chats') ?? '{}') as Map).forEach((k, v) => chats[k] = List<String>.from(v));
    final rs = _prefs.getString('reports');
    if (rs != null) {
      reports..clear()..addAll([for (final r in jsonDecode(rs)) Map<String, String>.from(r)]);
    }
    records.addAll([for (final r in jsonDecode(_prefs.getString('records') ?? '[]')) Map<String, String>.from(r)]);
    final stored = _prefs.getString('pets');
    if (stored != null) {
      pets..clear()..addAll([for (final j in jsonDecode(stored)) Pet.fromJson(j)]);
    }
    final u = _prefs.getString('profile');
    if (u != null) _profile = Map<String, String>.from(jsonDecode(u));
    if (_prefs.getBool('signedIn') ?? false) user = _profile;
  }

  void _commit() {
    _prefs.setStringList('saved', saved.toList());
    _prefs.setString('applied', jsonEncode(applied));
    if (answers != null) _prefs.setString('answers', jsonEncode(answers!.toJson()));
    _prefs.setBool('onboarded', onboarded);
    _prefs.setString('status', jsonEncode(status));
    _prefs.setString('visits', jsonEncode(visits));
    _prefs.setStringList('hidden', hidden.toList());
    _prefs.setStringList('interests', interests.toList());
    _prefs.setStringList('notices', notices);
    _prefs.setString('shelters', jsonEncode(shelters));
    _prefs.setString('stories', jsonEncode(stories));
    _prefs.setBool('dark', dark);
    _prefs.setBool('urdu', urdu);
    _prefs.setString('photos', jsonEncode(photos));
    _prefs.setString('links', jsonEncode(links));
    _prefs.setString('decisions', jsonEncode(decisions));
    _prefs.setBool('alerts', alerts);
    _prefs.setString('chats', jsonEncode(chats));
    _prefs.setString('reports', jsonEncode(reports));
    _prefs.setString('records', jsonEncode(records));
    _prefs.setString('pets', jsonEncode([for (final p in pets) p.toJson()]));
    if (_profile != null) {
      _prefs.setString('profile', jsonEncode(_profile));
    } else {
      _prefs.remove('profile');
    }
    _prefs.setBool('signedIn', user != null);
    notifyListeners();
    onCommit?.call();
  }

  void signIn(Map<String, String> u) {
    if (user == null && _profile != null && _profile!['email'] != u['email']) _clear();
    user = _profile = Map.of(u);
    _commit();
  }
  void signOut() { user = null; _commit(); }
  void _clear() { saved.clear(); applied.clear(); status.clear(); visits.clear(); records.clear(); notices.clear(); chats.clear(); interests.clear(); decisions.clear(); reports.clear(); answers = null; _prefs.remove('answers'); }
  void deleteAccount() { _clear(); user = _profile = null; _commit(); }
  void finishOnboarding() { onboarded = true; _commit(); }
  void toggleSaved(String id) { if (!saved.remove(id)) saved.add(id); _commit(); }
  void apply(String id, String reason) {
    if (applied.containsKey(id)) return;
    applied[id] = reason;
    _commit();
    onApply?.call(id, reason);
  }
  void withdraw(String id) { onWithdraw?.call(id); applied.remove(id); status.remove(id); visits.remove(id); _commit(); }
  void setAnswers(Answers a) { answers = a; _commit(); }
}

final store = Store();
