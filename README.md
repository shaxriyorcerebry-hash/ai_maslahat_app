# AI maslahatchi (Android)

Xalq qabulxonasi **AI maslahatchisi** — `info_kiosk` dagi AI bo'limining
Android telefonlar uchun mustaqil ilova ko'rinishi. Ilova ochilishi bilan
to'g'ridan-to'g'ri maslahatchi ekrani chiqadi: boshqa bo'lim, menyu yoki bosh
sahifa yo'q.

## Qanday ishlaydi

- **Ovozli suhbat.** Orbga tegilganda backend'dan vaqtinchalik Gemini Live
  kaliti (`POST /api/avatar/voice-token`) olinadi va suhbat ochiladi. Undan
  keyin foydalanuvchi bemalol gapiraveradi — savol qachon tugaganini Gemini'ning
  o'z ovoz-aktivligi aniqlaydi, javob esa ovoz bilan aytiladi va ekranda matn
  bo'lib chiqadi. Ikkinchi marta tegilsa suhbat yakunlanadi.
- **Yozib so'rash.** Gapirishni istamaganlar savolni yozishi mumkin. Suhbat
  ochiq bo'lsa yozilgan savol o'sha suhbatga qo'shiladi (javob ovozda), aks
  holda `POST /api/avatar/ask` orqali matnli javob keladi.
- **Uch til:** o'zbek, rus, ingliz. Til almashtirilsa ochiq suhbat yopiladi —
  til Live kaliti bilan birga tanlanadi.

Ovoz zanjiri (mikrofon → Gemini → karnay) ko'rinmas WebView ichidagi
JavaScript'da ishlaydi, Dart tomonga faqat *hodisalar* o'tadi — Windows
kioskdagi bilan bir xil yechim. Sahifa `http://localhost` dan beriladi:
mikrofon va ES-modul faqat xavfsiz manbada ishlaydi, `file://` da ikkalasi ham
ishlamaydi. Gemini SDK ilova ichiga qo'shilgan, ya'ni hech qanday CDN'ga
murojaat qilinmaydi.

## Sozlash

Backend manzili va ovoz nomi — [`lib/src/config.dart`](lib/src/config.dart).

## Buyruqlar

```bash
flutter run                 # qurilmada ishga tushirish
flutter test                # testlar
flutter analyze             # lint
flutter build apk --release # APK
```
