import 'ui.dart';
import 'lang.dart';
import 'package:flutter/material.dart';
import 'extras.dart';
import 'cloud.dart';
import 'data.dart';
import 'screens.dart';
import 'shelter.dart';
import 'care.dart';
import 'community.dart';
import 'settings.dart';
import 'admin.dart';

/// Returns true if signed in, otherwise opens sign-in.
bool signedIn(BuildContext c) {
  if (store.user != null) return true;
  open(c, const SignIn());
  return false;
}

class SignIn extends StatefulWidget {
  const SignIn({super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final form = GlobalKey<FormState>();
  String password = '';
  late final data = <String, String>{...?store.user};

  Widget field(String key, String label, String? Function(String) check) => TextFormField(
        initialValue: data[key],
        decoration: InputDecoration(labelText: label),
        validator: (v) => check((v ?? '').trim()),
        onSaved: (v) => data[key] = v!.trim(),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Your profile')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              Image.asset('assets/images/logo.png', height: 120),
              const Tx('Your account is created on first sign-in.'),
              field('name', 'Full name', (v) => v.isEmpty ? 'Enter your name' : null),
              field('email', 'Email', (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v) ? null : 'Enter a valid email'),
              field('phone', 'Phone (+923001234567)', (v) => RegExp(r'^\+923\d{9}$').hasMatch(v) ? null : 'Use +923XXXXXXXXX'),
              field('city', 'City', (v) => v.isEmpty ? 'Enter your city' : null),
              TextFormField(
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password (8 or more characters)'),
                validator: (v) => (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
                onSaved: (v) => password = v!,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  form.currentState!.save();
                  final email = data['email']!.toLowerCase();
                  data['email'] = email;
                  data.remove('hash');
                  final error = await busy(context, cloudSignIn(email, password));
                  if (!context.mounted) return;
                  if (error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                    return;
                  }
                  store.signIn(data);
                  Navigator.pop(context);
                },
                child: const Tx('Save profile'),
              ),
            ]),
          ),
        ),
      );
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext context) {
    final u = store.user;
    return ListView(padding: const EdgeInsets.all(22), children: [
      Tx('Profile', style: title),
      OutlinedButton(onPressed: () => open(context, const Notifications()), child: Text('Notifications (${store.notices.length})')),
      OutlinedButton(onPressed: () => open(context, const Settings()), child: const Tx('Settings')),
      OutlinedButton(onPressed: () => open(context, const Directory()), child: const Tx('Shelters and stories')),
      TextButton(onPressed: () => staffOnly(context, const Admin()), child: const Tx('Open admin demo mode')),
      FilledButton.tonal(onPressed: () => open(context, const Community()), child: const Tx('Community')),
      FilledButton.tonal(onPressed: () => open(context, const MyPets()), child: const Tx('My adopted pets')),
      OutlinedButton(onPressed: () => staffOnly(context, const Shelter()), child: const Tx('Open shelter demo mode')),
      if (u == null) ...[
        const Tx('You are browsing as a guest.'),
        FilledButton(onPressed: () => open(context, const SignIn()), child: const Tx('Create profile')),
      ] else ...[
        ListTile(title: Text(u['name']!), subtitle: Text('${u['email']}\n${u['phone']}\n${u['city']}')),
        OutlinedButton(onPressed: () => open(context, const SignIn()), child: const Tx('Edit profile')),
        TextButton(onPressed: () async { if (await confirm(context, 'Log out?')) { await cloudSignOut(); store.signOut(); }; }, child: const Tx('Log out')),
        TextButton(
          onPressed: () async {
            final yes = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(title: const Tx('Delete profile and all data?'), actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Tx('Cancel')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Tx('Delete')),
              ]),
            );
            if (yes != true) return;
            try {
              await busy(context, cloudDelete());
              store.deleteAccount();
            } catch (_) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete. Log in again and retry.')));
            }
          },
          child: const Tx('Delete account'),
        ),
      ],
    ]);
  }
}
