import 'screens.dart';
import 'ui.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'lang.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Settings')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(children: [
            SwitchListTile(title: const Tx('Dark mode'), value: store.dark, onChanged: (v) => store.setting(dark: v)),
            SwitchListTile(title: const Tx('In-app notifications'), value: store.alerts, onChanged: (v) => store.setting(alerts: v)),
            SwitchListTile(title: const Text('اردو'), value: store.urdu, onChanged: (v) => store.setting(urdu: v)),
            const ListTile(title: Tx('Privacy'), subtitle: Tx('Your data stays on this phone. Deleting your profile removes your applications, messages, saved pets and health records.')),
          ]),
        ),
      );
}

class Notifications extends StatelessWidget {
  const Notifications({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Tx('Notifications')),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
            if (store.notices.isEmpty) const EmptyArt('Nothing new.', art: 'empty'),
            for (final n in store.notices.reversed) Card(child: ListTile(leading: const Icon(Icons.notifications_outlined), title: Text(n))),
            if (store.notices.isNotEmpty) TextButton(onPressed: () async { if (await confirm(context, 'Clear all notifications?')) store.clearNotices(); }, child: const Tx('Clear all')),
          ]),
        ),
      );
}
