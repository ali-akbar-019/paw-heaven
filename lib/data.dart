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
}

const demoPets = [
  Pet('1', 'Bruno', 'Dog', 'Mixed breed', 'Adult', 'Large', 'Islamabad', 2, kids: true, pets: true, flat: false, vaccinated: true, story: 'Loves long walks and learns quickly.'),
  Pet('2', 'Mishti', 'Cat', 'Domestic shorthair', 'Young', 'Small', 'Rawalpindi', 1, kids: true, vaccinated: true, story: 'Curious, gentle and fond of windows.'),
  Pet('3', 'Simba', 'Cat', 'Persian mix', 'Senior', 'Medium', 'Lahore', 0, kids: false, pets: false, story: 'Prefers a quiet home and slow afternoons.'),
  Pet('4', 'Coco', 'Rabbit', 'Lop', 'Young', 'Small', 'Islamabad', 1, pets: false, vaccinated: false, story: 'Shy at first, then very social.'),
  Pet('5', 'Laila', 'Dog', 'Mixed breed', 'Baby', 'Medium', 'Karachi', 2, kids: true, pets: true, story: 'A playful puppy who needs training.'),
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
  bool onboarded = false;
  Map<String, String>? user, _profile;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    saved.addAll(_prefs.getStringList('saved') ?? []);
    applied.addAll(Map<String, String>.from(jsonDecode(_prefs.getString('applied') ?? '{}')));
    final a = _prefs.getString('answers');
    if (a != null) answers = Answers.fromJson(jsonDecode(a));
    onboarded = _prefs.getBool('onboarded') ?? false;
    final u = _prefs.getString('profile');
    if (u != null) _profile = Map<String, String>.from(jsonDecode(u));
    if (_prefs.getBool('signedIn') ?? false) user = _profile;
  }

  void _commit() {
    _prefs.setStringList('saved', saved.toList());
    _prefs.setString('applied', jsonEncode(applied));
    if (answers != null) _prefs.setString('answers', jsonEncode(answers!.toJson()));
    _prefs.setBool('onboarded', onboarded);
    if (_profile != null) {
      _prefs.setString('profile', jsonEncode(_profile));
    } else {
      _prefs.remove('profile');
    }
    _prefs.setBool('signedIn', user != null);
    notifyListeners();
  }

  void signIn(Map<String, String> u) {
    if (user == null && _profile != null && _profile!['email'] != u['email']) _clear();
    user = _profile = Map.of(u);
    _commit();
  }
  void signOut() { user = null; _commit(); }
  void _clear() { saved.clear(); applied.clear(); answers = null; _prefs.remove('answers'); }
  void deleteAccount() { _clear(); user = _profile = null; _commit(); }
  void finishOnboarding() { onboarded = true; _commit(); }
  void toggleSaved(String id) { if (!saved.remove(id)) saved.add(id); _commit(); }
  void apply(String id, String reason) { applied.putIfAbsent(id, () => reason); _commit(); }
  void withdraw(String id) { applied.remove(id); _commit(); }
  void setAnswers(Answers a) { answers = a; _commit(); }
}

final store = Store();
