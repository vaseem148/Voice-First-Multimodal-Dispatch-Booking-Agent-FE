// Written by tool/api/generate.dart out of the contract, tool/api/openapi.yaml. Changes belong there.
// dart format off
// ignore_for_file: type=lint

import 'package:nida_app/api/call.dart';
import 'package:nida_app/api/model.dart';
import 'package:nida_app/api/models.g.dart';

/// Every operation of the contract that the app uses, one method for each.
final class Api {
  const new(this._carrier);

  final Carrier _carrier;

  /// Whether the server and its database answer.
  Future<Health> getHealth() => _carrier.send(
    Call('getHealth', 'GET', '/api/health', read: (answer) => Health.fromJson(answer! as Json), open: true),
  );

  /// What the app needs before anybody signs in.
  Future<Config> getConfig() => _carrier.send(
    Call('getConfig', 'GET', '/api/config', read: (answer) => Config.fromJson(answer! as Json), open: true),
  );

  /// The communities that the company serves, landmarks and hubs.
  Future<Places> listPlaces() => _carrier.send(
    Call('listPlaces', 'GET', '/api/places', read: (answer) => Places.fromJson(answer! as Json), open: true),
  );

  /// Make an account for a customer and sign in. At most 10 new accounts from one address in an hour.
  Future<SignedIn> register({required RegisterRequest body}) => _carrier.send(
    Call('register', 'POST', '/api/auth/register', read: (answer) => SignedIn.fromJson(answer! as Json), body: body.toJson(), open: true),
  );

  /// Sign in with email address and password. The answer is the same for an unknown address, a wrong password and an account that is switched off.
  /// Attempts are counted before the password is looked at: 8 in 15 minutes for one address and one account, 30 for one address.
  Future<SignedIn> login({required LoginRequest body}) => _carrier.send(
    Call('login', 'POST', '/api/auth/login', read: (answer) => SignedIn.fromJson(answer! as Json), body: body.toJson(), open: true),
  );

  /// Sign in to the demo with one click. `customer` makes a new guest for this visitor, with a small history of their own, removed after two days.
  /// The other roles are shared accounts. At most 60 demo sign-ins from one address in an hour.
  Future<SignedIn> demoSignIn({required DemoSignInRequest body}) => _carrier.send(
    Call('demoSignIn', 'POST', '/api/auth/demo', read: (answer) => SignedIn.fromJson(answer! as Json), body: body.toJson(), open: true),
  );

  /// A new access token. A browser sends `{}` and its cookie, a phone its refresh token. The refresh token is replaced each time; the old one works
  /// for 30 more seconds, so that two tabs that reload together both stay signed in. One that is used later than that ends the session, because
  /// somebody else may have it.
  Future<SignedIn> refresh({required RefreshRequest body}) => _carrier.send(
    Call('refresh', 'POST', '/api/auth/refresh', read: (answer) => SignedIn.fromJson(answer! as Json), body: body.toJson(), open: true),
  );

  /// End this session on this device.
  Future<void> logout() => _carrier.send(
    Call('logout', 'POST', '/api/auth/logout', read: (_) {}),
  );

  /// Who is signed in.
  Future<Me> getMe() => _carrier.send(
    Call('getMe', 'GET', '/api/me', read: (answer) => Me.fromJson(answer! as Json)),
  );

  /// Change the own name, phone number or language. The shared demo accounts cannot be changed (`demo_account_read_only`).
  Future<Me> updateMe({required UpdateMeRequest body}) => _carrier.send(
    Call('updateMe', 'PATCH', '/api/me', read: (answer) => Me.fromJson(answer! as Json), body: body.toJson()),
  );

  /// A token for the live connection. Valid for 60 seconds and only for opening the connection. Fetch a new one before every attempt. It is sent as
  /// the subprotocol `base64url.bearer.phx.<token in base64url without padding>` next to `phoenix`, so that it is in no address and in no log.
  Future<SocketToken> createSocketToken() => _carrier.send(
    Call('createSocketToken', 'POST', '/api/socket-token', read: (answer) => SocketToken.fromJson(answer! as Json)),
  );

  /// Conversations, the newest first. A customer gets their own. Dispatchers and administrators get everybody's. A conversation in which the
  /// customer has not said anything yet is left out.
  Future<ConversationPage> listConversations({ConversationStatus? status, ConversationHandler? handler, ListConversationsNeeds? needs, ConversationOutcome? outcome, String? q, int? page, int? limit}) => _carrier.send(
    Call('listConversations', 'GET', '/api/conversations', read: (answer) => ConversationPage.fromJson(answer! as Json), query: {'status': ?status?.code, 'handler': ?handler?.code, 'needs': ?needs?.code, 'outcome': ?outcome?.code, 'q': ?q, 'page': ?page?.toString(), 'limit': ?limit?.toString()}),
  );

  /// Start talking, or go on. With `resume: true` the newest open conversation of the last two hours is returned with 200 when there is one.
  /// Otherwise a new one is made (201), already with the greeting of the agent. At most 5 open conversations for one customer (`too_many_open`):
  /// starting another closes the oldest that is idle for more than 10 minutes.
  Future<ConversationDetail> startConversation({required StartConversationRequest body}) => _carrier.send(
    Call('startConversation', 'POST', '/api/conversations', read: (answer) => ConversationDetail.fromJson(answer! as Json), body: body.toJson()),
  );

  /// One conversation with its last 200 messages. Tool calls are filled in for dispatchers and administrators only; a customer gets an empty list.
  Future<ConversationDetail> getConversation({required String id}) => _carrier.send(
    Call('getConversation', 'GET', '/api/conversations/${Uri.encodeComponent(id)}', read: (answer) => ConversationDetail.fromJson(answer! as Json)),
  );

  /// Messages after or before a number. `after_seq` fills a gap after a lost connection and replaces the live connection where a network blocks it.
  /// `before_seq` loads older ones. Always in the order of `seq`.
  Future<MessageList> listMessages({required String id, int? afterSeq, int? beforeSeq, int? limit}) => _carrier.send(
    Call('listMessages', 'GET', '/api/conversations/${Uri.encodeComponent(id)}/messages', read: (answer) => MessageList.fromJson(answer! as Json), query: {'after_seq': ?afterSeq?.toString(), 'before_seq': ?beforeSeq?.toString(), 'limit': ?limit?.toString()}),
  );

  /// Say something. The customer speaks as themselves; a dispatcher can write only while they have taken over (`wrong_state` otherwise) and only
  /// `kind: text`. The answer of the agent comes over the live connection, or with `listMessages`.
  /// `client_id` makes it safe to send again: the same number stores one message and answers with 200. `confirm` needs the `quote_id` of the open
  /// quote and is refused with `quote_expired`, `quote_superseded` or `slot_taken` only through the agent's reply, never here: what the customer
  /// said is always stored.
  /// The language of the answer: the one of the text when that is clear, otherwise `language` when it is sent, otherwise the one that the
  /// conversation has. At most 30 messages a minute.
  Future<Message> sendMessage({required String id, required SendMessageRequest body}) => _carrier.send(
    Call('sendMessage', 'POST', '/api/conversations/${Uri.encodeComponent(id)}/messages', read: (answer) => Message.fromJson(answer! as Json), body: body.toJson()),
  );

  /// A dispatcher takes over and the agent pauses. Twice by the same person changes nothing. When a colleague has it, the answer is
  /// `taken_by_other` with their name, unless `force` is true. The agent may finish the sentence that it is writing, for at most 8 seconds; what it
  /// has said by then is stored, and after it the dispatcher is announced.
  Future<Conversation> takeOver({required String id, required TakeOverRequest body}) => _carrier.send(
    Call('takeOver', 'POST', '/api/conversations/${Uri.encodeComponent(id)}/takeover', read: (answer) => Conversation.fromJson(answer! as Json), body: body.toJson()),
  );

  /// The agent goes on. The note is for the agent and is never shown to the customer. The agent takes facts from it, for example another day or
  /// place, and goes on with the open question or an offer.
  Future<Conversation> handBack({required String id, required HandBackRequest body}) => _carrier.send(
    Call('handBack', 'POST', '/api/conversations/${Uri.encodeComponent(id)}/handback', read: (answer) => Conversation.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Everybody is safe, booking may go on. For dispatchers. A customer says it with `sendMessage` and `kind: safe`. Without an emergency nothing
  /// changes.
  Future<Conversation> clearEmergency({required String id}) => _carrier.send(
    Call('clearEmergency', 'POST', '/api/conversations/${Uri.encodeComponent(id)}/safe', read: (answer) => Conversation.fromJson(answer! as Json)),
  );

  /// End a conversation. It can be read afterwards, but not continued. Twice changes nothing.
  Future<Conversation> closeConversation({required String id}) => _carrier.send(
    Call('closeConversation', 'POST', '/api/conversations/${Uri.encodeComponent(id)}/close', read: (answer) => Conversation.fromJson(answer! as Json)),
  );

  /// Store a photo before it is sent with a message or a finished job. The body is the picture itself. At most 2 MB and 4096 pixels on each side;
  /// the app makes it smaller first (1600 pixels, JPEG). What it is follows from its first bytes, not from its name. Position and camera data
  /// inside the file are removed. `problem` belongs to a conversation of the customer (at most 8), `proof` to a job of the technician (at most 6).
  /// A photo that no message and no finished job has used is removed after a day.
  Future<Photo> uploadPhoto({required PhotoPurpose purpose, String? conversationId, String? bookingId, required Uint8List bytes, required String contentType}) => _carrier.send(
    Call('uploadPhoto', 'POST', '/api/photos', read: (answer) => Photo.fromJson(answer! as Json), query: {'purpose': purpose.code, 'conversation_id': ?conversationId, 'booking_id': ?bookingId}, bytes: bytes, contentType: contentType),
  );

  /// The picture. For its owner, the customer of the booking, the technician of the job, dispatchers and administrators. Everybody else gets 404.
  /// It never changes, so the app may keep it.
  Future<Uint8List> getPhoto({required String id}) => _carrier.send(
    Call('getPhoto', 'GET', '/api/photos/${Uri.encodeComponent(id)}', read: (answer) => answer! as Uint8List),
  );

  /// Turn a recorded voice note into text. The body is the recording itself, at most 2 MB. The text comes back so that the customer can read it
  /// before it is sent; the recording is not stored. Without a transcription server (the default) the answer is `speech_off`.
  Future<Transcription> transcribeVoiceNote({required Language language, required Uint8List bytes, required String contentType}) => _carrier.send(
    Call('transcribeVoiceNote', 'POST', '/api/voice-notes', read: (answer) => Transcription.fromJson(answer! as Json), query: {'language': language.code}, bytes: bytes, contentType: contentType),
  );

  /// The catalogue, in the order in which it is shown. All of them, with `active` saying which can be booked. Customers are shown the active ones
  /// (`active=true`), an administrator sees and changes all.
  Future<ServiceList> listServices({Category? category, bool? active}) => _carrier.send(
    Call('listServices', 'GET', '/api/services', read: (answer) => ServiceList.fromJson(answer! as Json), query: {'category': ?category?.code, 'active': ?active?.toString()}, open: true),
  );

  /// Change price, duration or whether a service is offered. `version` is the one that was read. When somebody else has changed the service since,
  /// the answer is `conflict` with the current one. Quotes and bookings that exist keep their price; quotes of a service that is switched off
  /// cannot be booked any more.
  Future<Service> updateService({required String code, required UpdateServiceRequest body}) => _carrier.send(
    Call('updateService', 'PATCH', '/api/services/${Uri.encodeComponent(code)}', read: (answer) => Service.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Bookings. A customer gets their own, the newest first. Dispatchers and administrators get everybody's. `from` and `to` are days in Dubai and
  /// compare the start of the arrival window; both days are included.
  Future<BookingPage> listBookings({List<BookingState>? state, DateTime? from, DateTime? to, Category? category, String? areaId, String? unitId, String? q, ListBookingsSort? sort, int? page, int? limit}) => _carrier.send(
    Call('listBookings', 'GET', '/api/bookings', read: (answer) => BookingPage.fromJson(answer! as Json), query: {'state': ?state?.map((it) => it.code).join(','), 'from': ?writeDay(from), 'to': ?writeDay(to), 'category': ?category?.code, 'area_id': ?areaId, 'unit_id': ?unitId, 'q': ?q, 'sort': ?sort?.code, 'page': ?page?.toString(), 'limit': ?limit?.toString()}),
  );

  /// One booking with its history. A technician gets the jobs that are or were assigned to their unit. What is not theirs is `not_found` for
  /// everybody.
  Future<BookingDetail> getBooking({required String id}) => _carrier.send(
    Call('getBooking', 'GET', '/api/bookings/${Uri.encodeComponent(id)}', read: (answer) => BookingDetail.fromJson(answer! as Json)),
  );

  /// Tell the technician more. Building, flat and notes can be changed until the job has ended (`wrong_state` afterwards).
  Future<Booking> updateBooking({required String id, required UpdateBookingRequest body}) => _carrier.send(
    Call('updateBooking', 'PATCH', '/api/bookings/${Uri.encodeComponent(id)}', read: (answer) => Booking.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Cancel a booking. For a customer it is free until two hours before the window, and for an urgent job until the unit has left; after that it
  /// costs 50 dirhams, and once the unit has arrived only a dispatcher can cancel. `fee_fils` is the fee that the person has seen and agreed to:
  /// when it is another one by now, the answer is `fee_changed` with the current fee and nothing happens. Dispatchers set the fee to 0 or 5000.
  /// Twice changes nothing.
  Future<Booking> cancelBooking({required String id, required CancelBookingRequest body}) => _carrier.send(
    Call('cancelBooking', 'POST', '/api/bookings/${Uri.encodeComponent(id)}/cancel', read: (answer) => Booking.fromJson(answer! as Json), body: body.toJson()),
  );

  /// The technician reports the next step. accept, decline, depart, arrive, start, finish, fail, release: see `JobStep` for what each needs. A step
  /// that has been taken already is answered with 200 and changes nothing, so a phone can repeat it. A step that does not fit the state is
  /// `wrong_state` with the current state.
  /// `occurred_at` is when it happened on the phone. It may be up to 12 hours old, but not before the step it follows, and not ahead of now. The
  /// clock of a phone may be a minute wrong: then the nearest time that is possible is taken.
  Future<Booking> takeStep({required String id, required TakeStepRequest body}) => _carrier.send(
    Call('takeStep', 'POST', '/api/bookings/${Uri.encodeComponent(id)}/steps', read: (answer) => Booking.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Where the unit is and when it arrives. A customer sees the position only from departure to arrival; before and after it is null. The live
  /// topic `booking:<id>` sends the same object while the unit moves.
  Future<Track> trackBooking({required String id}) => _carrier.send(
    Call('trackBooking', 'GET', '/api/bookings/${Uri.encodeComponent(id)}/track', read: (answer) => Track.fromJson(answer! as Json)),
  );

  /// Let the simulated unit drive 20 times faster. For the customer who waits for it. Only in the demo (`demo_off` otherwise), only while a
  /// simulated unit is on its way, and only once for each trip. The trip is marked and counts in no figure about arrivals.
  Future<Track> speedUpDemo({required String id}) => _carrier.send(
    Call('speedUpDemo', 'POST', '/api/bookings/${Uri.encodeComponent(id)}/speed-up', read: (answer) => Track.fromJson(answer! as Json)),
  );

  /// The units for a job, the best first, each with the reasons.
  Future<CandidateList> listCandidates({required String id}) => _carrier.send(
    Call('listCandidates', 'GET', '/api/bookings/${Uri.encodeComponent(id)}/candidates', read: (answer) => CandidateList.fromJson(answer! as Json)),
  );

  /// Send this unit. Possible until the unit is on its way; to change it after that, release it first. Refused with `unit_not_fit` (skill, shift,
  /// switched off), `unit_busy`, or `would_break_booking` when the unit would then come too late to another job that it has. The same unit again
  /// changes nothing.
  Future<Booking> assignUnit({required String id, required AssignUnitRequest body}) => _carrier.send(
    Call('assignUnit', 'POST', '/api/bookings/${Uri.encodeComponent(id)}/assign', read: (answer) => Booking.fromJson(answer! as Json), body: body.toJson()),
  );

  /// The unit of the signed-in technician and its jobs. The jobs of a day in the order of the work, plus every job that is still open from before.
  Future<MyDay> getMyDay({DateTime? day}) => _carrier.send(
    Call('getMyDay', 'GET', '/api/my/day', read: (answer) => MyDay.fromJson(answer! as Json), query: {'day': ?writeDay(day)}),
  );

  /// Everything on the dispatcher's board at this moment. Units, open jobs (today's, and older or urgent ones that are not finished), live
  /// conversations, alerts and the figures of the day. The live topic `board` keeps it up to date; the app loads it again after every reconnect and
  /// every minute.
  Future<Board> getBoard() => _carrier.send(
    Call('getBoard', 'GET', '/api/board', read: (answer) => Board.fromJson(answer! as Json)),
  );

  /// The technicians and trucks.
  Future<UnitList> listUnits({UnitKind? kind, Skill? skill, UnitDuty? duty}) => _carrier.send(
    Call('listUnits', 'GET', '/api/units', read: (answer) => UnitList.fromJson(answer! as Json), query: {'kind': ?kind?.code, 'skill': ?skill?.code, 'duty': ?duty?.code}),
  );

  /// Take a unit off duty, or bring it back. Off: its jobs that have not begun go back to the queue and are planned again at once; the answer says
  /// how many, and which of them no other unit can take. A unit that is with a customer finishes there first. Bring back with `off_until: null`.
  Future<DutyChange> setDuty({required String id, required SetDutyRequest body}) => _carrier.send(
    Call('setDuty', 'POST', '/api/units/${Uri.encodeComponent(id)}/duty', read: (answer) => DutyChange.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Compute the best plan for the jobs of a day that nobody has accepted yet. Changes nothing. For every arrival window the Hungarian algorithm
  /// finds the assignment with the least driving; next to it stand the driving of the current plan and of a simple nearest-first plan.
  Future<Plan> previewPlan({required PlanRequest body}) => _carrier.send(
    Call('previewPlan', 'POST', '/api/dispatch/plan', read: (answer) => Plan.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Carry out a plan that was previewed. The fingerprint names the preview: what it was computed from and what it changes. When a job or a unit is
  /// different by now, or the same plan would no longer come out, nothing is applied and the answer is `plan_outdated`: look at a new preview.
  Future<Plan> applyPlan({required ApplyPlanRequest body}) => _carrier.send(
    Call('applyPlan', 'POST', '/api/dispatch/plan/apply', read: (answer) => Plan.fromJson(answer! as Json), body: body.toJson()),
  );

  /// The figures of a period, next to the period before it.
  Future<Kpis> getKpis({int? days}) => _carrier.send(
    Call('getKpis', 'GET', '/api/kpis', read: (answer) => Kpis.fromJson(answer! as Json), query: {'days': ?days?.toString()}),
  );

  /// The colleagues, and the customers with an account, by name. Guests of the demo are among them. Simulated customers are not, and neither are
  /// customers who only write over the WhatsApp-style channel.
  Future<UserPage> listUsers({Role? role, bool? disabled, String? q, int? page, int? limit}) => _carrier.send(
    Call('listUsers', 'GET', '/api/users', read: (answer) => UserPage.fromJson(answer! as Json), query: {'role': ?role?.code, 'disabled': ?disabled?.toString(), 'q': ?q, 'page': ?page?.toString(), 'limit': ?limit?.toString()}),
  );

  /// Add a colleague.
  Future<User> createUser({required CreateUserRequest body}) => _carrier.send(
    Call('createUser', 'POST', '/api/users', read: (answer) => User.fromJson(answer! as Json), body: body.toJson()),
  );

  /// Change the role of a person or switch their account off. Takes effect at once: their sessions end and their live connections close. Nobody
  /// changes their own account here, the shared accounts and the guests of the demo cannot be changed (`demo_account_read_only`), and the last
  /// active administrator stays one (`last_admin`).
  Future<User> updateUser({required String id, required UpdateUserRequest body}) => _carrier.send(
    Call('updateUser', 'PATCH', '/api/users/${Uri.encodeComponent(id)}', read: (answer) => User.fromJson(answer! as Json), body: body.toJson()),
  );

  /// What people with rights have done, the newest first.
  Future<ActivityPage> listActivity({ActivityAction? action, int? page, int? limit}) => _carrier.send(
    Call('listActivity', 'GET', '/api/activity', read: (answer) => ActivityPage.fromJson(answer! as Json), query: {'action': ?action?.code, 'page': ?page?.toString(), 'limit': ?limit?.toString()}),
  );

  /// Act as a customer who writes on WhatsApp. Builds the webhook that Meta would send, signs it and hands it to the real webhook code. The answers
  /// of the agent are given back in the shape in which they would go to the Cloud API. Nothing leaves this server.
  Future<SimulatedWhatsapp> simulateWhatsapp({required SimulateWhatsappRequest body}) => _carrier.send(
    Call('simulateWhatsapp', 'POST', '/api/simulator/whatsapp', read: (answer) => SimulatedWhatsapp.fromJson(answer! as Json), body: body.toJson()),
  );
}
