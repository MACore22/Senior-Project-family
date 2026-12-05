// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/offline_assistant.dart';
import 'voice_preview.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({
    super.key,
    required this.assistant,
    required this.owner,
    required this.arabic,
  });
  final AssistantRepository assistant;
  final String owner;
  final bool arabic;
  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final input = TextEditingController();
  final scroll = ScrollController();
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
    scroll.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    try {
      final list = await widget.assistant.list(widget.owner);
      final items = selected == null
          ? <AssistantMessage>[]
          : await widget.assistant.messages(widget.owner, selected!);
      if (!mounted) return;
      setState(() {
        conversations = list;
        messages = items;
        error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) {
          scroll.animateTo(
            scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
          );
        }
      });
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

  Future<void> sendText(String text, {bool clearInput = false}) async {
    final value = text.trim();
    if (value.isEmpty) return;
    await run(() async {
      final id = selected ?? await widget.assistant.create(widget.owner);
      selected = id;
      await widget.assistant.send(
        widget.owner,
        id,
        value,
        arabic: widget.arabic,
      );
      if (clearInput) input.clear();
    });
  }

  Widget topic(String label, String question, IconData icon) => ActionChip(
    avatar: Icon(icon, size: 18),
    label: Text(label),
    onPressed: busy ? null : () => sendText(question),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      children: [
        if (!keyboard)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: scheme.surface,
                    child: Icon(
                      Icons.smart_toy_rounded,
                      color: scheme.primary,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('أهلاً، كيف أساعدك؟', 'Hello, how can I help?'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          tr(
                            'مساعد محلي • دون اتصال',
                            'Offline assistant • on this device',
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('معاينة الصوت', 'Voice preview'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => VoicePreview(arabic: widget.arabic),
                      ),
                    ),
                    icon: const Icon(Icons.graphic_eq_rounded),
                  ),
                ],
              ),
            ),
          ),
        if (!keyboard)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 5),
            child: Text(
              tr(
                'إجابات محددة مسبقاً، وليست ذكاءً توليدياً. محادثاتك خاصة ومحفوظة على هذا الجهاز.',
                'Predefined answers, not generative AI. Your conversations are private and stay on this device.',
              ),
              style: theme.textTheme.bodySmall,
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(error!, style: TextStyle(color: scheme.error)),
          ),
        if (selected == null) ...[
          if (!keyboard)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  topic(
                    tr('ساعدني أذاكر', 'Study help'),
                    tr('الكسور', 'Explain fractions'),
                    Icons.menu_book_rounded,
                  ),
                  topic(
                    tr('كيف أحمي نفسي؟', 'Online safety'),
                    tr('الأمان على الإنترنت', 'Online safety'),
                    Icons.shield_outlined,
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => run(() async {
                            selected = await widget.assistant.create(
                              widget.owner,
                            );
                          }),
                    icon: const Icon(Icons.add_comment_outlined),
                    label: Text(tr('محادثة جديدة', 'New conversation')),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: tr('حذف الكل', 'Clear history'),
                  onPressed: busy || conversations.isEmpty
                      ? null
                      : () async {
                          if (await confirm(
                            tr(
                              'حذف كل المحادثات؟',
                              'Delete all conversations?',
                            ),
                          )) {
                            await run(
                              () => widget.assistant.clear(widget.owner),
                            );
                          }
                        },
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: conversations.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.forum_outlined,
                              size: 54,
                              color: scheme.primary.withValues(alpha: .65),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr(
                                'لا توجد محادثات بعد.',
                                'No conversations yet.',
                              ),
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(
                                'اختر موضوعاً أو اكتب رسالتك للبدء.',
                                'Choose a topic or write a message to begin.',
                              ),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: conversations.length,
                    itemBuilder: (context, index) {
                      final c = conversations[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: scheme.primaryContainer,
                            child: Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: scheme.primary,
                            ),
                          ),
                          title: Text(
                            '${tr('محادثة', 'Conversation')} ${c.id}',
                          ),
                          subtitle: Text(
                            c.created.toLocal().toString().substring(0, 16),
                          ),
                          onTap: busy
                              ? null
                              : () => run(() async {
                                  selected = c.id;
                                }),
                          trailing: IconButton(
                            tooltip: tr('حذف', 'Delete'),
                            icon: const Icon(Icons.delete_outline),
                            onPressed: busy
                                ? null
                                : () async {
                                    if (await confirm(
                                      tr(
                                        'حذف المحادثة؟',
                                        'Delete conversation?',
                                      ),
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
                      );
                    },
                  ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          selected = null;
                        }),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(tr('المحادثات', 'Conversations')),
                ),
                const Spacer(),
                IconButton(
                  tooltip: tr('حذف المحادثة', 'Delete conversation'),
                  onPressed: busy
                      ? null
                      : () async {
                          if (await confirm(
                            tr('حذف المحادثة؟', 'Delete conversation?'),
                          )) {
                            await run(() async {
                              await widget.assistant.delete(
                                widget.owner,
                                selected!,
                              );
                              selected = null;
                            });
                          }
                        },
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
          if (!keyboard)
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  topic(
                    tr('الأمان الرقمي', 'Online safety'),
                    tr('الأمان على الإنترنت', 'Online safety'),
                    Icons.shield_outlined,
                  ),
                  const SizedBox(width: 8),
                  topic(
                    tr('التنمر', 'Bullying'),
                    tr('التنمر', 'Bullying'),
                    Icons.favorite_outline,
                  ),
                  const SizedBox(width: 8),
                  topic(
                    tr('الكسور', 'Fractions'),
                    tr('الكسور', 'Explain fractions'),
                    Icons.menu_book_outlined,
                  ),
                  const SizedBox(width: 8),
                  topic(
                    tr('النوم والشاشة', 'Sleep and screens'),
                    tr('النوم والشاشة', 'Sleep and screen habits'),
                    Icons.bedtime_outlined,
                  ),
                ],
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      tr(
                        'اكتب ما يدور في بالك أو اختر موضوعاً.',
                        'Write a message or choose a topic.',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  )
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return Align(
                        alignment: message.isUser
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!message.isUser) ...[
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: scheme.primaryContainer,
                                    child: Icon(
                                      Icons.smart_toy_rounded,
                                      size: 19,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 15,
                                    ),
                                    decoration: BoxDecoration(
                                      color: message.isUser
                                          ? scheme.primaryContainer
                                          : scheme.surface,
                                      borderRadius: BorderRadius.circular(22),
                                      border: Border.all(
                                        color: scheme.outlineVariant.withValues(
                                          alpha: .35,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          message.text,
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                                fontSize: 16,
                                                height: 1.7,
                                              ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          TimeOfDay.fromDateTime(
                                            message.time.toLocal(),
                                          ).format(context),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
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
        if (busy)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                tr('يكتب…', 'Typing…'),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .6),
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      maxLength: 2000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: tr(
                          'اكتب رسالتك هنا...',
                          'Write your message...',
                        ),
                        counterText: '',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (value) => sendText(value, clearInput: true),
                    ),
                  ),
                  Tooltip(
                    message: tr('إرسال', 'Send'),
                    child: FilledButton(
                      onPressed: busy
                          ? null
                          : () => sendText(input.text, clearInput: true),
                      style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(14),
                        minimumSize: const Size(48, 48),
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        semanticLabel: tr('إرسال', 'Send'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
