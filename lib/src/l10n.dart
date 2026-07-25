/// Lightweight three-language localisation (Uzbek / Russian / English).
///
/// Strings are stored as `[uz, ru, en]` triples and resolved by [Lang.index].
library;

enum Lang { uz, ru, en }

extension LangLabel on Lang {
  /// Short label shown on the language switch.
  String get label => switch (this) {
        Lang.uz => "O'Z",
        Lang.ru => 'РУ',
        Lang.en => 'EN',
      };
}

/// Translated UI strings for a single language.
class Tr {
  const Tr(this.lang);
  final Lang lang;

  String _p(List<String> v) => v[lang.index];

  String get appTitle =>
      _p(const ['AI maslahatchi', 'AI-консультант', 'AI advisor']);

  String get orgName => _p(const [
        'Xalq qabulxonasi',
        'Народная приёмная',
        "People's Reception",
      ]);

  String get aiIntro => _p(const [
        "Assalomu alaykum! Men qabulxonaning AI maslahatchisiman. Qabul tartibi, hujjatlar va xizmatlar bo'yicha savollaringizga javob beraman. Suhbatni boshlash uchun mikrofonga teging yoki savolingizni yozing.",
        'Здравствуйте! Я AI-консультант приёмной. Отвечу на вопросы о порядке приёма, документах и услугах. Коснитесь микрофона, чтобы начать разговор, или напишите вопрос.',
        "Hello! I'm the reception's AI advisor. I can answer questions about reception procedures, documents and services. Touch the microphone to start talking, or type your question.",
      ]);
  String get aiTapToSpeak => _p(const [
        'Suhbatni boshlash uchun mikrofonga tegining',
        'Коснитесь микрофона, чтобы начать разговор',
        'Touch the microphone to start talking',
      ]);
  String get aiListening => _p(const [
        'Eshitmoqdaman — gapiring',
        'Слушаю — говорите',
        'Listening — please speak',
      ]);
  String get aiSpeaking => _p(const [
        'Javob aytilmoqda...',
        'Озвучиваю ответ...',
        'Speaking the answer...',
      ]);
  String get aiThinking =>
      _p(const ["O'ylayapman...", 'Думаю...', 'Thinking...']);
  String get aiConnecting =>
      _p(const ['Ulanmoqda...', 'Подключение...', 'Connecting...']);
  String get aiTapToStop => _p(const [
        "Suhbatni tugatish uchun yana teging",
        'Коснитесь ещё раз, чтобы завершить',
        'Touch again to end the conversation',
      ]);
  String get aiMicDenied => _p(const [
        'Mikrofonga ruxsat berilmadi — savolingizni yozing',
        'Доступ к микрофону запрещён — напишите вопрос',
        'Microphone permission denied — type your question instead',
      ]);
  String get aiVoiceFailed => _p(const [
        "Ovozli suhbat ochilmadi — savolingizni yozib yuboring",
        'Голосовой разговор не открылся — напишите вопрос',
        'Voice session failed — please type your question',
      ]);
  String get aiQuickTitle =>
      _p(const ['Tayyor savollar', 'Готовые вопросы', 'Quick questions']);
  String get aiInputHint => _p(const [
        'Savolingizni yozing...',
        'Напишите ваш вопрос...',
        'Type your question...',
      ]);
  String get aiOffline => _p(const [
        "Kechirasiz, bu savolga aniq javob topa olmadim. Iltimos, boshqacha yozing yoki qabulxona xodimiga murojaat qiling. Qabulxona ish vaqti: Dushanba–Juma 9:00–18:00.",
        'Извините, я не нашёл точного ответа на этот вопрос. Пожалуйста, переформулируйте или обратитесь к сотруднику приёмной. Режим работы: Пн–Пт 9:00–18:00.',
        'Sorry, I could not find a precise answer. Please rephrase or contact the reception staff. Working hours: Mon–Fri 9:00–18:00.',
      ]);
  String get clearChat =>
      _p(const ['Suhbatni tozalash', 'Очистить разговор', 'Clear chat']);

  /// The opening line the live advisor is told to say, verbatim, when a
  /// conversation starts — a fixed greeting keeps it from launching into a
  /// monologue.
  String get aiGreetingPrompt => _p(const [
        'Aynan quyidagi jumlani, so\'zma-so\'z, boshqa hech narsa qo\'shmasdan ayting: "Assalomu alaykum! Men Xalq qabulxonasining maslahatchisiman. Savolingizni ayting."',
        'Скажите ровно следующую фразу, дословно, ничего не добавляя: "Здравствуйте! Я консультант Народной приёмной. Задайте ваш вопрос."',
        'Say exactly the following sentence, word for word, adding nothing: "Hello! I am the People\'s Reception advisor. Please ask your question."',
      ]);

  /// Four ready-made questions, the fastest way into a conversation.
  List<String> get quickQuestions => switch (lang) {
        Lang.uz => const [
            'Qabulga qanday yozilaman?',
            'Qanday hujjatlar kerak?',
            "Murojaat qancha vaqtda ko'riladi?",
            'Qabul kunlari qachon?',
          ],
        Lang.ru => const [
            'Как записаться на приём?',
            'Какие документы нужны?',
            'Сколько рассматривается обращение?',
            'Когда дни приёма?',
          ],
        Lang.en => const [
            'How do I book an appointment?',
            'What documents are required?',
            'How long does a review take?',
            'When are reception days?',
          ],
      };
}
