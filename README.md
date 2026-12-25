# Nida, the app

**"My AC is not cooling, I am in Dubai Marina, tomorrow after six." One sentence, one yes, and a technician is booked.** Nida
(نداء, _a call_) answers for a home repair and roadside company in Dubai. The customer talks, a ticket fills itself, a price
comes back, and the yes books it. Then the van is on the map.

This repository is the app for everybody who has to do with it: customers, technicians, dispatchers and the administrator.
Flutter, for the web, Android and iOS, in English and Arabic.
Server (Elixir, Phoenix, PostgreSQL): **[Voice-First-Multimodal-Dispatch-Booking-Agent-BE](https://github.com/vaseem148/Voice-First-Multimodal-Dispatch-Booking-Agent-BE)**

![Three phones: a sentence and the ticket it fills, the price, the van on the map](docs/pictures/one-sentence.webp)

_What Nida has understood stands on the ticket. The yes books it, and the van is on its way._

![The board of the dispatchers: conversations, the map of Dubai, promises](docs/pictures/board.webp)

_The same moment on the other side: every conversation, every unit and every promise of the day, live._

> "Nida Home & Road", its people, its vans and its bookings are made up, and their phone numbers and plates belong to nobody. The
> places are real.

[See it in two minutes](#see-it-in-two-minutes) · [When the network blinks](#when-the-network-blinks) ·
[A board to look at all day](#a-board-to-look-at-all-day) · [Dubai, drawn](#dubai-drawn) · [Two directions](#two-directions-one-page) ·
[Without a mouse, without a screen](#without-a-mouse-without-a-screen) · [Quick start](#quick-start) · [Tests](#tests) ·
[Deploy](#deploy) · [Limits](#limits)

## See it in two minutes

1. On the first page, choose **Customer**. Tap the large button and speak, or write: _My AC is not cooling, I am in Dubai Marina, as
   soon as possible._
2. The ticket on top fills itself. Press **Yes, book it**, and follow the van. **Demo: drive faster** saves you the wait.
3. Open a second window and choose **Dispatcher**. Your conversation is on the board, with what Nida understood and which tools she
   called. Press **Take over** and write as a person; the customer sees who is talking now. **Hand back to Nida** takes a note along,
   and she goes on from there.
4. Choose **Technician** on a phone: accept a job, drive, arrive, take a photo, finish. Switch the network off in between.

![A dispatcher has taken over a conversation, in the evening look](docs/pictures/takeover.webp)

_A person has taken over. Nida is silent and keeps reading._

|                                                                                                             |                                                                                   |
| ----------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- |
| ![A booking in Arabic and the job of a technician, on two phones](docs/pictures/arabic-and-technician.webp) | ![The plan of a day: what it saves, and every change](docs/pictures/plan.webp) |

## When the network blinks

A page that books something must not lose a sentence, and must not send a van twice. Most of the thinking is here:

- **A message has its number before it leaves the phone.** When the answer never arrives, it goes out again with the same number, and
  the server stores it once. What was said in the last two minutes goes by itself when the network returns. What is older waits for a
  tap: an hour later it may not be meant any more. ([`state/talk.dart`](lib/state/talk.dart))
- **What comes back has an order without holes.** A message that is too early waits for those before it, and a hole is asked for.
- **The live connection is a wish, not a condition.** A page follows a topic and is told what changes. In a network that lets no
  WebSocket through, the app asks instead, and no page can tell the difference. ([`live/live.dart`](lib/live/live.dart))
- **Technicians work in basements.** Each step stands on the page at once, is written down on the device with the time at which it was
  taken, and goes to the server in order as soon as it can. If the office has changed the job meanwhile, the step is taken back and
  the page says why. ([`state/outbox.dart`](lib/state/outbox.dart))
- **One tap at a time.** A button that does something cannot be pressed twice, and an answer that never comes gives it back.

```mermaid
flowchart LR
  E["Voice<br/>speech/"] -- "words" --> T["Conversation<br/>state/"]
  H["Keyboard, photo, place"] --> T
  T -- "a message with its number,<br/>again until it is stored" --> S["Server"]
  S -- "words, ticket, price, booking" --> L["Live<br/>live/"]
  L -- "no WebSocket: ask" --> S
  L --> T
  T --> P["Bubbles and ticket"]
  T -- "sentence by sentence" --> M["Voice of Nida<br/>speech/"]
```

## A board to look at all day

A dispatcher has it open for eight hours, so it is quiet:

- **Rows wait for the hand.** A list changes at most every five seconds, and never while somebody moves the mouse over it or has a
  finger on it. Nobody opens the wrong job because a new one pushed it down. Danger does not wait.
  ([`steady_list.dart`](lib/features/desk/board/steady_list.dart))
- **Vans drive, they do not jump.** The server tells every two seconds where a unit is, and between two places it moves evenly. Fifty
  vans on their way make the map paint again, not the lists.
- **A promise is a gauge.** It shows how many minutes are in hand, and what is late stands on top. One click further stands who else could
  go, and why the others cannot: on another job until 18:40, or then another promise would be late.
- **Everything has an address.** Filters, days, tabs and the job at the side are in it, so a link shows a colleague the same.
- **The plan of tomorrow** compares what is with what could be, names each change, and touches nothing before somebody uses it.

One hue carries all data. Orange belongs to the one thing that a customer should press, and to nobody on the board.

## Dubai, drawn

The map is a drawing of our own: coast, islands, parks, roads, runways and the metro in two levels of detail, made from
OpenStreetMap by [a script](tool/assets/map.py), 72 KB together. It is there with the first picture, takes the colours of day and
evening, asks no other host and needs no network. From zoom 14 on the streets of OpenStreetMap fade in, coloured to match; when they
cannot be loaded, the drawing stays.

Typeface, icons and engine come from this site as well. Nothing is asked anywhere else until somebody zooms into a map.

## Two directions, one page

In Arabic the whole app is mirrored, and one sentence can still hold a booking `ND-482137`, a plate and a phone number, each of which
reads from left to right and stays in one piece. Counting has six plural forms. People and places have a name in both languages.

The app opens in English on every device, and in Arabic only under `/ar`. A [test](test/app/language_test.dart) opens every page as
every role on a device that is set to Arabic: no Arabic letter on an English page, no English word on an Arabic one.

## Without a mouse, without a screen

Flutter paints on a canvas, and a screen reader finds nothing there but what the app tells it. So every button has a name, reading goes
through one panel after the other, and everything can be reached and pressed with the keyboard.

The [checks in the browser](drive/drive.mjs) have no other way in: they find and press what a screen reader finds. That is how a real
one was found: with a screen reader on, a field was deaf after any other button had been pressed, and the second message of a
conversation was lost. The browser moves the focus and Flutter is not told;
[`field_focus_web.dart`](lib/app/web/field_focus_web.dart) tells it.

## Quick start

Needs Flutter 3.50 and the [server](https://github.com/vaseem148/Voice-First-Multimodal-Dispatch-Booking-Agent-BE) on port 4019.

```bash
flutter pub get
flutter run -d chrome    # http://localhost:3019, everything under /api goes to the server (web_dev_config.yaml)
```

One click on the first page signs you in, without a password.

**Without the server** there is something to see as well: the first page plays its film, `/gallery` shows every component in every state
(`/ar/gallery` in Arabic), and `LOOK=pictures flutter test test/look` writes the pages as pictures, with the examples of the contract
as their data.

```bash
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
flutter build web --release --wasm --no-web-resources-cdn
dart run tool/first_page.dart     # what a visitor waits for; fails above 3,500 KB
dart run tool/serve.dart          # that build on http://localhost:3019, with the addresses and headers of vercel.json

cd drive && pnpm install
pnpm drive                        # the checks in the browser, against that build and the server
pnpm pictures                     # the pictures of this page
```

`pnpm drive` needs Node 24 and uses the Chrome that is installed. Set `CHROME` if it is somewhere else.

| Concern  | Choice                                                                                                                              |
| -------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| State    | Riverpod. A widget sees providers, never HTTP, JSON or a socket                                                                     |
| Contract | [The client](tool/api/generate.dart) is generated from the server's `openapi.yaml`. A word it does not know yet is no crash         |
| Live     | Phoenix Channels with a small client of our own that only listens. Everything that somebody wants goes over HTTP and can be repeated |
| Voice    | The recognition and the voices that the browser or the phone brings, behind two interfaces, `Ear` and `Mouth`. Where nothing listens, a recording goes to the server |
| Map      | flutter_map, with our drawing as its lowest layer                                                                                   |
| Look     | One typeface for both scripts (Alan Sans), Phosphor icons. Every pair of colours that meets is [measured](test/design/contrast_test.dart) in both looks |

```
lib/
  api/        the generated client, sessions, repeating
  live/       the live connection, and asking without one
  state/      conversation, outbox, board: what is true, without widgets
  speech/     hearing and speaking
  map/        the drawing, vans, trips
  design/     colours, type and every component, one import
  features/   talk, bookings, jobs, desk, media, sign-in
  l10n/       every word in both languages, numbers, money, days
drive/        the checks in the browser, the pictures
tool/         client, map, typeface and icons are made here
```

## Tests

1,260 tests run on GitHub with every push, and in less than three minutes on a laptop. 17 checks in the browser need the server as
well, so they run on the laptop only.

- **Every page without a server.** A stand-in answers with the examples of the contract, so a test breaks when the contract changes.
  Each page is opened in English by day and in Arabic in the evening, in a large window, on a phone, and on 360 pixels with letters 1.6
  times as large, and nothing may stick out.
- **The conversation** ([`talk_test`](test/state/talk_test.dart)): events that come twice, too early or not at all, and a network that
  dies before or after the server has stored a message.
- **The outbox** ([`outbox_test`](test/state/outbox_test.dart)): a day in a basement, an app that is closed in between, a job that
  somebody else has changed.
- **The browser** ([`drive.mjs`](drive/drive.mjs)), headless Chrome against the built app and the real server: from one sentence to the
  van and its cancellation, a visit that is moved, somebody who speaks, a browser that cannot listen, takeover and handing back, danger,
  a technician who finishes with a photo, Arabic, the simulator, a network that goes away, the keyboard alone. Then every page of every
  role at 390, 820, 1024 and 1440 pixels, light and dark, English and Arabic. One line in the console is a failure, and so is a button
  without a name.

The recognition of speech is played by the script, the voice is the real one of Chrome.

## Deploy

`vercel.json` holds everything for Vercel: `/api` is passed on to the server, so that the cookie of a session belongs to this site, every
address that is no file answers with the app, and the headers let the page talk to itself, the server and the tiles of OpenStreetMap
only. Vercel has no Flutter, so the app is built where Flutter is, and the result goes up:

```bash
flutter build web --release --wasm --no-web-resources-cdn
npx vercel build --prod && npx vercel deploy --prebuilt --prod
```

1. Deploy the server first (its README says how).
2. If it is not at `nida-api.onrender.com`, change the host in `vercel.json`. It is there twice: in `rewrites` and in
   `Content-Security-Policy`. Vercel does not pass WebSockets on, so the live connection goes to the server directly.
3. Give the address of this site to the server as `WEB_ORIGINS`.

The free server sleeps after a quarter of an hour. Then the first page says so, plays its film, and lets people in when it is awake.

## Limits

- **Never deployed yet.** Everything here was tried and photographed on one computer.
- **Seen in Chrome only.** Safari and Firefox have not shown it. Android and iOS come from the same code, but no phone has run
  the app yet.
- **Hearing is up to the browser.** Chrome turns speech into text on servers of Google. Where a browser cannot, as Firefox, a recording
  goes to the server, which needs a service that writes it down (`SPEECH_URL`); that was tried with a stand-in only, and without it one
  writes. Nida keeps the text, never the sound. How well she hears in a loud street was not measured.
- **The first visit loads about 3.2 MB**, half of it the engine of Flutter. A drawing is there before, but it is slower than a page
  made of HTML, and a search engine reads little of it.
- **Photos that wait** for the network are kept in memory in a browser. Whoever closes it before finishes the job with the note only,
  and without a note has to finish it again.
- **No push messages.** A technician hears of a job while the app is open.
- **Times of arrival are estimates** of the server, without real roads; the line of a trip on the map is one too.
- The simulator of the WhatsApp-style channel shows what a real connection would exchange. It is connected to nothing.

## License

[MIT](LICENSE). Alan Sans and Noto are under the SIL Open Font License, Phosphor Icons under the MIT licence; their texts are in
`assets/licences` and on the licence page of the app. The map is made from data of
[OpenStreetMap](https://www.openstreetmap.org/copyright), © OpenStreetMap contributors, under the ODbL.
