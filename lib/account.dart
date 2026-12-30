import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'extras.dart';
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
        appBar: AppBar(title: const Text('Your profile')),
        body: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(children: [
              const Text('Demo profile, kept only on this phone.'),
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
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  form.currentState!.save();
                  final email = data['email']!.toLowerCase();
                  data['email'] = email;
                  final hash = sha256.convert(utf8.encode('$email:$password')).toString();
                  if (!store.passwordOk(email, hash)) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Wrong password for this profile.')));
                    return;
                  }
                  data['hash'] = hash;
                  store.signIn(data);
                  Navigator.pop(context);
                },
                child: const Text('Save profile'),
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
      Text('Profile', style: title),
      OutlinedButton(onPressed: () => open(context, const Notifications()), child: Text('Notifications (${store.notices.length})')),
      OutlinedButton(onPressed: () => open(context, const Settings()), child: const Text('Settings')),
      OutlinedButton(onPressed: () => open(context, const Directory()), child: const Text('Shelters and stories')),
      TextButton(onPressed: () => staffOnly(context, const Admin()), child: const Text('Open admin demo mode')),
      FilledButton.tonal(onPressed: () => open(context, const Community()), child: const Text('Community')),
      FilledButton.tonal(onPressed: () => open(context, const MyPets()), child: const Text('My adopted pets')),
      OutlinedButton(onPressed: () => staffOnly(context, const Shelter()), child: const Text('Open shelter demo mode')),
      if (u == null) ...[
        const Text('You are browsing as a guest.'),
        FilledButton(onPressed: () => open(context, const SignIn()), child: const Text('Create profile')),
      ] else ...[
        ListTile(title: Text(u['name']!), subtitle: Text('${u['email']}\n${u['phone']}\n${u['city']}')),
        OutlinedButton(onPressed: () => open(context, const SignIn()), child: const Text('Edit profile')),
        TextButton(onPressed: store.signOut, child: const Text('Log out')),
        TextButton(
          onPressed: () async {
            final yes = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(title: const Text('Delete profile and all data?'), actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
              ]),
            );
            if (yes == true) store.deleteAccount();
          },
          child: const Text('Delete account'),
        ),
      ],
    ]);
  }
}
