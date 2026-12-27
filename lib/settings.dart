import 'package:flutter/material.dart';
import 'data.dart';
import 'lang.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(children: [
            SwitchListTile(title: const Text('Dark mode'), value: store.dark, onChanged: (v) => store.setting(dark: v)),
            SwitchListTile(title: const Text('In-app notifications'), value: store.alerts, onChanged: (v) => store.setting(alerts: v)),
            SwitchListTile(title: const Text('اردو (partial)'), value: store.urdu, onChanged: (v) => store.setting(urdu: v)),
            const ListTile(title: Text('Privacy'), subtitle: Text('Your data stays on this phone. Deleting your profile removes your applications, messages, saved pets and health records.')),
          ]),
        ),
      );
}

class Notifications extends StatelessWidget {
  const Notifications({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Notifications')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
            if (store.notices.isEmpty) const Text('Nothing new.'),
            for (final n in store.notices.reversed) Card(child: ListTile(leading: const Icon(Icons.notifications_outlined), title: Text(n))),
            if (store.notices.isNotEmpty) TextButton(onPressed: store.clearNotices, child: const Text('Clear all')),
          ]),
        ),
      );
}
