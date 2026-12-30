import 'lang.dart';
import 'package:flutter/material.dart';
import 'data.dart';
import 'screens.dart';

List<Widget> threads(BuildContext context, bool asShelter) => [
      if (store.chats.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Tx('No messages yet. Use "Ask about this pet" on a pet page.')),
      for (final e in store.chats.entries)
        ListTile(
          leading: const Icon(Icons.chat_bubble_outline),
          title: Text(store.pet(e.key).name),
          subtitle: Text(e.value.last.substring(2), maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () => open(context, Chat(e.key, asShelter: asShelter)),
        ),
    ];

class Chat extends StatefulWidget {
  const Chat(this.petId, {super.key, this.asShelter = false});
  final String petId;
  final bool asShelter;
  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> {
  final input = TextEditingController();
  @override
  void dispose() { input.dispose(); super.dispose(); }

  void send() {
    final text = input.text.trim();
    if (text.isEmpty) return;
    store.send(widget.petId, '${widget.asShelter ? 's' : 'a'}:$text');
    input.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${store.pet(widget.petId).name} · ${widget.asShelter ? 'reply as shelter' : 'ask the shelter'}')),
        body: Column(children: [
          Expanded(
            child: ListenableBuilder(
              listenable: store,
              builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
                for (final m in store.chats[widget.petId] ?? <String>[])
                  Align(
                    alignment: m.startsWith('s') == widget.asShelter ? Alignment.centerRight : Alignment.centerLeft,
                    child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(m.substring(2)))),
                  ),
              ]),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(child: TextField(controller: input, decoration: const InputDecoration(hintText: 'Message'), onSubmitted: (_) => send())),
                IconButton(tooltip: 'Send', onPressed: send, icon: const Icon(Icons.send)),
              ]),
            ),
          ),
        ]),
      );
}
