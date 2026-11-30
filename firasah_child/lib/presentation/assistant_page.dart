// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firasah_parent/design/hisn_theme.dart';

import '../services/offline_assistant.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({
    super.key,
    required this.assistant,
    required this.owner,
    required this.arabic,
  });
  final OfflineAssistant assistant;
  final String owner;
  final bool arabic;
  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final input = TextEditingController();
  List<AssistantConversation> conversations = [];
  List<AssistantMessage> messages = [];
  int? selected;
  bool busy = false;
  String? error;
  String tr(String a, String e) => widget.arabic ? a : e;
  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    try {
      final list = await widget.assistant.list(widget.owner);
      final items = selected == null
          ? <AssistantMessage>[]
          : await widget.assistant.messages(widget.owner, selected!);
      if (mounted) {
        setState(() {
          conversations = list;
          messages = items;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            'تعذر تحميل المحادثات.',
            'Could not load conversations.',
          ),
        );
      }
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      await reload();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            'تعذر إتمام العملية. حاول مجدداً.',
            'Could not complete the action. Please retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<bool> confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('حذف', 'Delete')),
            ),
          ],
        ),
      ) ??
      false;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (selected == null && MediaQuery.viewInsetsOf(context).bottom == 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: HisnWelcomeCard(
            title: tr('أهلاً، كيف أساعدك؟', 'Hello, how can I help?'),
            subtitle: tr(
              'اسأل عن الدراسة أو السلامة على الإنترنت',
              'Ask about study or staying safe online',
            ),
            icon: Icons.chat_bubble_outline_rounded,
          ),
        ),
      if (MediaQuery.viewInsetsOf(context).bottom == 0)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Text(
            tr(
              'مساعد غير متصل بإجابات محددة، وليس ذكاءً توليدياً. محادثاتك محفوظة محلياً ولا تُشارك.',
              'Offline assistant with predefined responses, not generative AI. Your conversations stay private on this device.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      if (error != null)
        Text(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (selected == null) ...[
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              label: Text(tr('ساعدني أذاكر', 'Study help')),
              onPressed: busy
                  ? null
                  : () => sendTopic(tr('الكسور', 'Explain fractions')),
            ),
            ActionChip(
              label: Text(tr('كيف أحمي نفسي؟', 'Online safety')),
              onPressed: busy
                  ? null
                  : () => sendTopic(tr('الأمان على الإنترنت', 'Online safety')),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      selected = await widget.assistant.create(widget.owner);
                    }),
              child: Text(tr('محادثة جديدة', 'New conversation')),
            ),
            OutlinedButton(
              onPressed: busy || conversations.isEmpty
                  ? null
                  : () async {
                      if (await confirm(
                        tr('حذف كل المحادثات؟', 'Delete all conversations?'),
                      )) {
                        await run(() => widget.assistant.clear(widget.owner));
                      }
                    },
              child: Text(tr('حذف الكل', 'Clear history')),
            ),
          ],
        ),
        Expanded(
          child: conversations.isEmpty
              ? Center(
                  child: Text(
                    tr('لا توجد محادثات بعد.', 'No conversations yet.'),
                  ),
                )
              : ListView.builder(
                  itemCount: conversations.length,
                  itemBuilder: (context, index) {
                    final c = conversations[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          title: Text(
                            '${tr('محادثة', 'Conversation')} ${c.id}',
                          ),
                          subtitle: Text(
                            c.created.toLocal().toString().substring(0, 16),
                          ),
                          onTap: () => run(() async {
                            selected = c.id;
                          }),
                          trailing: IconButton(
                            tooltip: tr('حذف', 'Delete'),
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (await confirm(
                                tr('حذف المحادثة؟', 'Delete conversation?'),
                              )) {
                                await run(
                                  () => widget.assistant.delete(
                                    widget.owner,
                                    c.id,
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ] else ...[
        Row(
          children: [
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      selected = null;
                    }),
              icon: const Icon(Icons.arrow_back),
              label: Text(tr('المحادثات', 'Conversations')),
            ),
            if (busy) Text(tr('يكتب…', 'Typing…')),
          ],
        ),
        Wrap(
          spacing: 6,
          children: [
            ActionChip(
              label: Text(tr('الأمان الرقمي', 'Online safety')),
              onPressed: busy
                  ? null
                  : () => sendTopic(tr('الأمان على الإنترنت', 'Online safety')),
            ),
            ActionChip(
              label: Text(tr('التنمر', 'Bullying')),
              onPressed: busy
                  ? null
                  : () => sendTopic(tr('التنمر', 'Bullying')),
            ),
            ActionChip(
              label: Text(tr('الكسور', 'Fractions')),
              onPressed: busy
                  ? null
                  : () => sendTopic(tr('الكسور', 'Explain fractions')),
            ),
            ActionChip(
              label: Text(tr('النوم والشاشة', 'Sleep and screens')),
              onPressed: busy
                  ? null
                  : () => sendTopic(
                      tr('النوم والشاشة', 'Sleep and screen habits'),
                    ),
            ),
          ],
        ),
        Expanded(
          child: ListView.builder(
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final m = messages[index];
              return Align(
                alignment: m.isUser
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Card(
                  color: m.isUser
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.surface,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(m.text),
                        const SizedBox(height: 4),
                        Text(
                          m.time.toLocal().toString().substring(0, 16),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: tr('رسالتك', 'Your message'),
                    counterText: '',
                  ),
                  onSubmitted: (_) => send(),
                ),
              ),
              IconButton(
                onPressed: busy ? null : send,
                icon: const Icon(Icons.send),
                tooltip: tr('إرسال', 'Send'),
              ),
            ],
          ),
        ),
      ),
    ],
  );
  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty) return;
    await run(() async {
      final id = selected ?? await widget.assistant.create(widget.owner);
      selected = id;
      await widget.assistant.send(
        widget.owner,
        id,
        text,
        arabic: widget.arabic,
      );
      input.clear();
    });
  }

  Future<void> sendTopic(String text) async {
    await run(() async {
      final id = selected ?? await widget.assistant.create(widget.owner);
      selected = id;
      await widget.assistant.send(
        widget.owner,
        id,
        text,
        arabic: widget.arabic,
      );
    });
  }
}
