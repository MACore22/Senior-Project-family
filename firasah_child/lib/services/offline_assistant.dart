import 'package:firasah_parent/data/sqlite_account_repository.dart';
import 'package:firasah_parent/domain/account_repository.dart';

import 'assistant_service.dart';

class AssistantMessage {
  const AssistantMessage(this.text, this.isUser, this.time);
  final String text;
  final bool isUser;
  final DateTime time;
}

class AssistantConversation {
  const AssistantConversation(this.id, this.created);
  final int id;
  final DateTime created;
}

abstract class AIProvider {
  String respond(String text, {required bool arabic});
}

class LocalAssistantProvider implements AIProvider, AssistantProvider {
  @override
  Future<String> reply(String text, {required bool arabic}) async =>
      respond(text, arabic: arabic);
  @override
  String respond(String text, {required bool arabic}) {
    final t = text.toLowerCase();
    bool has(List<String> words) => words.any(t.contains);
    if (has([
      'abuse',
      'hurt me',
      'unsafe',
      'bully',
      'bullied',
      'تنمر',
      'يؤذيني',
      'يضربني',
      'خائف',
    ])) {
      return arabic
          ? 'آسف لأنك تمر بهذا. ليس عليك مواجهة الأمر وحدك. إذا كان شخص في المنزل غير آمن، تحدث إلى شخص بالغ آمن تثق به خارج المنزل، مثل معلم أو مرشد. إذا كنت في خطر فوري، اطلب مساعدة طارئة محلية من مكان آمن. لا تشارك تفاصيل تحدد هويتك هنا.'
          : 'I am sorry this is happening. You do not have to face it alone. If someone at home is unsafe, talk to a safe adult outside the home, such as a teacher or counselor. If you are in immediate danger, seek local emergency help from a safe place. You do not need to share identifying details here.';
    }
    if (has(['fraction', 'fractions', 'كسور', 'كسر'])) {
      return arabic
          ? 'الكسر يمثل جزءاً من كل. مثلاً 1/2 يعني جزءاً واحداً من جزأين متساويين، و 2/4 يساوي 1/2.'
          : 'A fraction represents part of a whole. For example, 1/2 is one of two equal parts; 2/4 equals 1/2.';
    }
    if (has(['hello', 'مرحبا', 'السلام']) || RegExp(r'\bhi\b').hasMatch(t)) {
      return arabic
          ? 'مرحباً! أنا برنامج مساعد يعمل دون اتصال. يمكنني مشاركة نصائح عن الدراسة والأمان الرقمي.'
          : 'Hello! I am an offline software assistant. I can share study and online safety tips.';
    }
    if (has([
      'password',
      'safety',
      'online',
      'كلمة المرور',
      'الأمان',
      'الانترنت',
    ])) {
      return arabic
          ? 'استخدم كلمة مرور قوية ومختلفة، ولا تشارك معلوماتك الشخصية. إذا أزعجك شيء، توقف وتحدث إلى شخص بالغ آمن تثق به.'
          : 'Use a strong, unique password and keep personal information private. If something online upsets you, stop and talk to a safe adult you trust.';
    }
    if (has(['study', 'school', 'homework', 'دراسة', 'المدرسة', 'واجب'])) {
      return arabic
          ? 'قسّم واجبك إلى خطوات صغيرة، وابدأ بأسهل خطوة. خذ استراحة قصيرة ثم راجع ما تعلمته. يمكن لمعلمك مساعدتك إذا احتجت شرحاً.'
          : 'Break homework into small steps, start with one you understand, then take a short break and review. Ask your teacher for an explanation when needed.';
    }
    if (has(['screen', 'sleep', 'وقت', 'النوم', 'شاشة'])) {
      return arabic
          ? 'جرّب استراحات منتظمة، وابتعد عن الشاشة قبل النوم، واختر وقتاً للأنشطة الأخرى التي تحبها.'
          : 'Try regular breaks, put screens away before bedtime, and make time for other activities you enjoy.';
    }
    return arabic
        ? 'أنا مساعد تجريبي بإجابات محددة، ولا أعرف إجابة هذا السؤال. جرّب سؤالي عن الدراسة أو الأمان الرقمي أو عادات الشاشة، أو تحدث إلى شخص بالغ آمن تثق به.'
        : 'I am an offline assistant with predefined answers, so I cannot answer that question. Ask about studying, online safety, or screen habits, or talk to a safe adult you trust.';
  }
}

abstract interface class AssistantRepository {
  Future<int> create(String owner);
  Future<List<AssistantConversation>> list(String owner);
  Future<List<AssistantMessage>> messages(String owner, int id);
  Future<void> send(String owner, int id, String text, {required bool arabic});
  Future<void> delete(String owner, int id);
  Future<void> clear(String owner);
}

class OfflineAssistant implements AssistantRepository {
  OfflineAssistant._(this.accounts, this.service);
  final SqliteAccountRepository accounts;
  final AssistantService service;
  static Future<OfflineAssistant> open(
    SqliteAccountRepository accounts, {
    AssistantService? service,
  }) async {
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS assistant_conversations (id INTEGER PRIMARY KEY AUTOINCREMENT, owner TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, created TEXT NOT NULL)',
    );
    await accounts.db.execute(
      'CREATE TABLE IF NOT EXISTS assistant_messages (id INTEGER PRIMARY KEY AUTOINCREMENT, conversation INTEGER NOT NULL REFERENCES assistant_conversations(id) ON DELETE CASCADE, text TEXT NOT NULL, is_user INTEGER NOT NULL, created TEXT NOT NULL)',
    );
    return OfflineAssistant._(
      accounts,
      service ?? AssistantService(local: LocalAssistantProvider()),
    );
  }

  Future<void> _check(String owner) async {
    final session = await accounts.restoreSession();
    if (session?.id != owner || session?.role != AccountRole.child) {
      throw StateError('Child session required');
    }
  }

  @override
  Future<int> create(String owner) async {
    await _check(owner);
    return accounts.db.insert('assistant_conversations', {
      'owner': owner,
      'created': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<AssistantConversation>> list(String owner) async {
    await _check(owner);
    final rows = await accounts.db.query(
      'assistant_conversations',
      where: 'owner = ?',
      whereArgs: [owner],
      orderBy: 'id DESC',
    );
    return rows
        .map(
          (r) => AssistantConversation(
            r['id'] as int,
            DateTime.parse(r['created'] as String),
          ),
        )
        .toList();
  }

  Future<void> _checkConversation(String owner, int id) async {
    await _check(owner);
    final rows = await accounts.db.query(
      'assistant_conversations',
      columns: ['id'],
      where: 'id = ? AND owner = ?',
      whereArgs: [id, owner],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('Conversation unavailable');
  }

  @override
  Future<List<AssistantMessage>> messages(String owner, int id) async {
    await _checkConversation(owner, id);
    final rows = await accounts.db.query(
      'assistant_messages',
      where: 'conversation = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    return rows
        .map(
          (r) => AssistantMessage(
            r['text'] as String,
            r['is_user'] == 1,
            DateTime.parse(r['created'] as String),
          ),
        )
        .toList();
  }

  @override
  Future<void> send(
    String owner,
    int id,
    String text, {
    required bool arabic,
  }) async {
    await _checkConversation(owner, id);
    final input = text.trim();
    if (input.isEmpty || input.length > 2000) {
      throw ArgumentError('Message must contain 1–2000 characters');
    }
    final reply = await service.reply(input, arabic: arabic);
    await _checkConversation(owner, id);
    final now = DateTime.now().toIso8601String();
    await accounts.db.transaction((tx) async {
      await tx.insert('assistant_messages', {
        'conversation': id,
        'text': input,
        'is_user': 1,
        'created': now,
      });
      await tx.insert('assistant_messages', {
        'conversation': id,
        'text': reply,
        'is_user': 0,
        'created': now,
      });
    });
  }

  @override
  Future<void> delete(String owner, int id) async {
    await _checkConversation(owner, id);
    await accounts.db.delete(
      'assistant_conversations',
      where: 'id = ? AND owner = ?',
      whereArgs: [id, owner],
    );
  }

  @override
  Future<void> clear(String owner) async {
    await _check(owner);
    await accounts.db.delete(
      'assistant_conversations',
      where: 'owner = ?',
      whereArgs: [owner],
    );
  }
}
