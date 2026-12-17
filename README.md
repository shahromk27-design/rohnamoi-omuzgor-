# Роҳнамои омӯзгор · Flutter 0.1.0

Нусхаи санҷишии аввал. Талаботи пурраи лоиҳа дар `SPEC_TJ.md` ва ҳолати иҷро дар `STATUS_TJ.md` ҷой доранд.

## Оғози кор

Дар Windows тамоми ZIP-ро бароред ва `START_WINDOWS.bat`-ро кушоед. Баста CPython 3.13.17-и сайёри Windows x64 дорад. Иҷозатномаи он дар `runtime/windows-x64/LICENSE.txt` ҷойгир аст. Дар дигар меъмориҳо Python 3.10 ё навтар лозим аст. Барнома дар браузер аз `http://127.0.0.1:8765/` кушода мешавад. То анҷоми кор равзанаи серверро кушода монед. Дар Mac ё Linux метавонед `python3 server/server.py --port 8765 --open` иҷро кунед. Барои нашри веб бо HTTPS ҷузвдони `build/web`-ро истифода баред.

Дар iPhone [нусхаи веб](https://rohnamoi-omuzgor-flutter.mustafo9919s.chatgpt.site/)‑ро дар Safari бо ҳисоби ChatGPT-и соҳиби барнома кушоед ва аз менюи мубодила **Add to Home Screen**-ро интихоб кунед. Нусхаи аслии iPhone барои насб имзои Apple ва паҳнкунӣ тавассути TestFlight ё App Store талаб мекунад.

## Истифода

- **Сохтани конспект** — ном ва маълумоти дарсро пур карда, «Нигоҳ доштан»-ро пахш кунед. Конспект аз саҳифаи асосӣ ё бахши «Нақша-конспекти дарс» боз мешавад.
- **Word / Excel / PDF** — аз муҳаррир файл бароред. «Чоп», Ctrl+P ё Cmd+P ҷараёни чопро мекушояд. Муҳаррири №37 матни Word ва варақи якуми Excel-ро ворид мекунад. Форматбандии мураккаб, тасвирҳо ва варақҳои дигар баъд аз табдил гум мешаванд. Формулаи одии SUM дар Excel дастгирӣ мешавад.
- **WhatsApp** — рақами байналмилалӣ ва матни пешнависро тафтиш кунед. Баъд чат дар WhatsApp кушода мешавад. Барои замимаи файл, аввал Word, Excel ё PDF-ро зеркашӣ кунед ва сипас файлро дар чат замима кунед.
- **Видеоонлайн** — пайванди Zoom ё рақами ҷаласаро ворид кунед. Барои видеодарс бо Jitsi рамзи утоқ созед ва даъватро мубодила кунед. Видео дар Zoom ё браузер кушода мешавад.
- **Танзимот** — маълумот дар ҳамин насб ё браузер нигоҳ дошта мешавад. Барои гузаронидан ба дастгоҳи дигар, нусхаи JSON гиред ва аз «Ворид кардани нусхаи эҳтиётӣ» истифода баред.

## Таҳия

Flutter 3.32.8 ва Dart 3.8 бо версияҳои дар `pubspec.lock` маҳкамшуда.

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
flutter build web --release --no-web-resources-cdn
flutter build apk --release --split-per-abi
```

Дар Windows бо Visual Studio ва Desktop development with C++ фармони `flutter build windows --release`-ро иҷро кунед. Дар Mac бо Xcode фармонҳои `flutter build macos --release` ва барои бастаи Apple `flutter build ipa` дастрасанд. Сохтҳои аслии Windows/iOS/macOS-ро дар муҳити Linux тасдиқ кардан имкон надошт. Ҷараёни GitHub Actions дар `.github/workflows/build.yml` ҷой дорад. Сохтҳои Android бо танзими пешфарз барои санҷиш имзо мешаванд. Барои нашри расмӣ имзои истеҳсолиро ҷудогона танзим кунед.

## Пайвастҳои Zoom ва AI

Сервери `server/server.py` барои кори маҳаллӣ ба Python 3.10+ ниёз дорад. Барои кор аз телефон серверро зери HTTPS дар хостинги ваколатдори муассиса ҷойгир кунед. Ин сервер барои санҷиш ва истифодаи як маъмур пешбинӣ шудааст. Барои насби муассисавӣ идоракунии ҳисоби инфиродӣ, маҳдудияти дархостҳо ва журналгузории маъмуриро дар прокси ё API татбиқ кунед.

| Тағйирёбанда | Истифода |
|---|---|
| ROHNAMOI_API_TOKEN | Рамзи сервери на кам аз 24 аломат |
| ROHNAMOI_ALLOWED_ORIGINS | Агар веб алоҳида ҷойгир бошад, URL-и аниқи HTTPS-и иҷозатдодашударо гузоред |
| OPENAI_API_KEY | Калиди API-и сервер |
| OPENAI_MODEL | Номи модели дастрас дар ҳисоби API |
| ZOOM_ACCOUNT_ID | Account ID аз Zoom Server-to-Server OAuth |
| ZOOM_CLIENT_ID | Client ID аз ҳамон барнома |
| ZOOM_CLIENT_SECRET | Client Secret аз ҳамон барнома |
| ZOOM_HOST_USER | Рақами корбар ё нишонии Zoom-и мизбони ваколатдор |

Ҳуқуқи эҷоди ҷаласаи мизбонро дар Zoom Marketplace фаъол кунед. Суроғаи серверро дар «Танзимот → Сервери AI» гузоред. Ҳангоми эҷоди ҷаласа ё пешнависи AI барнома рамзи серверро мепурсад. Калидҳои Zoom ва OpenAI фақат дар сервер нигоҳ дошта мешаванд.

- [Zoom Server-to-Server OAuth](https://developers.zoom.us/docs/internal-apps/s2s-oauth/)
- [OpenAI Responses API](https://platform.openai.com/docs/api-reference/responses)
- [WhatsApp Click to Chat](https://faq.whatsapp.com/5913398998672934)
- [Flutter барои iOS](https://docs.flutter.dev/deployment/ios)

- [CPython барои Windows](https://www.python.org/downloads/windows/)
