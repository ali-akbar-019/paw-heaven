import 'ui.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'dart:convert';
import 'extras.dart';
import 'lang.dart';
import 'package:google_fonts/google_fonts.dart';
import 'account.dart';
import 'filters.dart';
import 'messages.dart';

void open(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));
TextStyle get title => GoogleFonts.dmSerifDisplay(fontSize: 30);

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int i = 0;
  static const slides = ['Find your companion.', 'Give them a second chance.', 'Build a lifetime of memories.'];
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Spacer(),
              Flexible(flex: 6, child: Image.asset('assets/images/onboard_${i + 1}.png')),
              const SizedBox(height: 32),
              Text(tr(slides[i]), style: title, textAlign: TextAlign.center),
              const Spacer(),
              FilledButton(
                  onPressed: () => i < 2 ? setState(() => i++) : store.finishOnboarding(),
                  child: Text(tr(i < 2 ? 'Next' : 'Get started'))),
              TextButton(onPressed: store.finishOnboarding, child: Text(tr('Skip'))),
            ]),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  String query = '', species = 'All';
  final filters = Filters();

  Widget page(String heading, List<Widget> children) =>
      ListView(padding: const EdgeInsets.all(22), children: [Text(tr(heading), style: title), const SizedBox(height: 16), ...children]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final found = store.pets.where((p) => store.available(p) &&
              (species == 'All' || p.species == species) && filters.allows(p) &&
              '${p.name} ${p.breed} ${p.city}'.toLowerCase().contains(query.toLowerCase())).toList();
          final a = store.answers;
          if (a != null) found.sort((x, y) {
            final mx = match(x, a), my = match(y, a);
            final b = mx.blockers.length.compareTo(my.blockers.length);
            return b != 0 ? b : my.score.compareTo(mx.score);
          });
          final saved = store.pets.where((p) => store.saved.contains(p.id)).toList();
          final applications = store.pets.where((p) => store.applied.containsKey(p.id)).toList();
          final pages = [
            page('A home for every paw.', [
              const Tx('Demo listings. These are not real animals.'),
              TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name, breed or city')),
              Wrap(spacing: 8, children: [
                for (final s in ['All', 'Dog', 'Cat', 'Rabbit', 'Bird'])
                  ChoiceChip(label: Text(s), selected: species == s, onSelected: (_) => setState(() => species = s)),
              ]),
              OutlinedButton.icon(
                onPressed: () => showFilters(context, filters, () => setState(() {})),
                icon: const Icon(Icons.tune),
                label: Text('Filters (${filters.on.length})'),
              ),
              OutlinedButton(onPressed: () => open(context, const Quiz()), child: Text(a == null ? 'Find my match' : 'Edit match answers')),
              if (found.isEmpty) const EmptyArt('No pets found. Try another search.'),
              for (final p in found) PetTile(p),
            ]),
            page('Saved', [if (saved.isEmpty) const EmptyArt('Tap the heart on a pet to save it.'), if (saved.length > 1)
              OutlinedButton(onPressed: () => pickAndCompare(context, saved), child: const Tx('Compare pets')),
              for (final p in saved) PetTile(p)]),
            page('My applications', [
              if (applications.isEmpty) const EmptyArt('No applications yet.'),
              for (final p in applications) ...[
                PetTile(p),
                Row(children: [
                  Expanded(child: Text('${store.statusOf(p.id)}${store.visits[p.id] == null ? '' : ' · Visit ${store.visits[p.id]}'}')),
                  if (!store.closed(p.id)) TextButton(onPressed: () async { if (await confirm(context, 'Withdraw this application?')) store.withdraw(p.id); }, child: const Tx('Withdraw')),
                ]),
              ],
            ]),
            page('Messages', threads(context, false)),
            const Profile(),
          ];
          return Scaffold(
            body: SafeArea(child: pages[tab]),
            bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: [
              NavigationDestination(icon: Icon(Icons.home_outlined), label: tr('Discover')),
              NavigationDestination(icon: Icon(Icons.favorite_border), label: tr('Saved')),
              NavigationDestination(icon: Icon(Icons.assignment_outlined), label: tr('Applications')),
              NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: tr('Messages')),
              NavigationDestination(icon: Icon(Icons.person_outline), label: tr('Profile')),
            ]),
          );
        },
      );
}

class PetTile extends StatelessWidget {
  const PetTile(this.p, {super.key});
  final Pet p;
  @override
  Widget build(BuildContext context) {
    final m = store.answers == null ? null : match(p, store.answers!);
    return Card(
      child: ListTile(
        leading: PetAvatar(p.id),
        title: Text('${p.name} · ${p.age}'),
        subtitle: Text('${p.breed}, ${p.city}${m == null ? '' : '\n${m.score}% match${m.blockers.isEmpty ? '' : ' · check concerns'}'}'),
        trailing: IconButton(tooltip: 'Save', icon: Icon(store.saved.contains(p.id) ? Icons.favorite : Icons.favorite_border), onPressed: () { if (signedIn(context)) store.toggleSaved(p.id); }),
        onTap: () => open(context, Details(p)),
      ),
    );
  }
}

class Details extends StatelessWidget {
  const Details(this.p, {super.key});
  final Pet p;
  String known(bool? v) => v == null ? 'Not known' : (v ? 'Yes' : 'No');
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final m = store.answers == null ? null : match(p, store.answers!);
          final done = store.applied.containsKey(p.id);
          return Scaffold(
            appBar: AppBar(title: Text(p.name)),
            body: ListView(padding: const EdgeInsets.all(22), children: [
              if (store.photos[p.id] != null) Image.memory(base64Decode(store.photos[p.id]!), height: 240, fit: BoxFit.cover),
              Text(p.story, style: title),
              Text('${p.species} · ${p.breed} · ${p.size} · ${p.city}'),
              const SizedBox(height: 16),
              if (store.links[p.id] != null) ListTile(leading: const Icon(Icons.home_work_outlined), title: Text(store.links[p.id]!)),
              Text('Vaccinated: ${known(p.vaccinated)}\nGood with children: ${known(p.kids)}\nGood with pets: ${known(p.pets)}\nApartment suitable: ${known(p.flat)}'),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: () { if (signedIn(context)) open(context, Chat(p.id)); }, child: const Tx('Ask about this pet')),
              if (m != null) Text('${m.score}% match (guidance only)\n${m.blockers.isEmpty ? 'No major concerns found.' : m.blockers.join('\n')}'),
            ]),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(onPressed: done || !store.available(p) ? null : () { if (signedIn(context)) open(context, Apply(p)); }, child: Text(done ? 'Already applied' : store.available(p) ? 'Apply to adopt' : 'Not available')),
              ),
            ),
          );
        },
      );
}

class Apply extends StatefulWidget {
  const Apply(this.p, {super.key});
  final Pet p;
  @override
  State<Apply> createState() => _ApplyState();
}

class _ApplyState extends State<Apply> {
  final reason = TextEditingController();
  String home = 'Apartment', experience = 'First pet';
  bool agreed = false;
  @override
  void dispose() { reason.dispose(); super.dispose(); }
  Widget choose(String value, List<String> all, void Function(String) set) => DropdownButton<String>(
        value: value,
        isExpanded: true,
        items: [for (final x in all) DropdownMenuItem(value: x, child: Text(x))],
        onChanged: (v) => setState(() => set(v!)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Apply for ${widget.p.name}')),
        body: ListView(padding: const EdgeInsets.all(22), children: [
          choose(home, ['Apartment', 'House with yard', 'House without yard'], (v) => home = v),
          choose(experience, ['First pet', 'Had pets before', 'Have pets now'], (v) => experience = v),
          TextField(controller: reason, maxLines: 4, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Why do you want to adopt?')),
          CheckboxListTile(value: agreed, onChanged: (v) => setState(() => agreed = v!), title: const Tx('I accept the responsibility of long-term care')),
          FilledButton(
              onPressed: agreed && reason.text.trim().isNotEmpty
                  ? () { store.apply(widget.p.id, '$home · $experience\n${reason.text.trim()}'); toast(context, 'Application saved'); Navigator.pop(context); }
                  : null,
              child: const Tx('Save application')),
        ]),
      );
}

class Quiz extends StatefulWidget {
  const Quiz({super.key});
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  final a = store.answers == null ? Answers() : Answers.fromJson(store.answers!.toJson());
  Widget q(String text, bool v, void Function(bool) set) => SwitchListTile(title: Text(tr(text)), value: v, onChanged: (x) => setState(() => set(x)));
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Your lifestyle')),
        body: ListView(padding: const EdgeInsets.all(22), children: [
          q('I live in an apartment', a.flat, (v) => a.flat = v),
          q('Children live with me', a.kids, (v) => a.kids = v),
          q('I have other pets', a.otherPets, (v) => a.otherPets = v),
          q('I have owned a pet before', a.experienced, (v) => a.experienced = v),
          q('I am away more than 8 hours a day', a.longHours, (v) => a.longHours = v),
          q('My pet budget is tight', a.lowBudget, (v) => a.lowBudget = v),
          const Tx('Activity level'),
          Slider(value: a.energy.toDouble(), max: 2, divisions: 2, label: ['Calm', 'Moderate', 'Active'][a.energy], onChanged: (v) => setState(() => a.energy = v.round())),
          FilledButton(onPressed: () { store.setAnswers(a); Navigator.pop(context); }, child: const Tx('Show matches')),
        ]),
      );
}

class EmptyArt extends StatelessWidget {
  const EmptyArt(this.message, {super.key, this.art = 'empty'});
  final String art;
  final String message;
  @override
  Widget build(BuildContext context) => Column(children: [
        Image.asset('assets/images/$art.png', height: 220),
        Text(message, textAlign: TextAlign.center),
      ]);
}
