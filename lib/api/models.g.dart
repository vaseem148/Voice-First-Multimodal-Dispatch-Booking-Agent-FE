// Written by tool/api/generate.dart out of the contract, tool/api/openapi.yaml. Changes belong there.
// dart format off
// ignore_for_file: type=lint

import 'package:nida_app/api/model.dart';

/// What went wrong, for the program. In brackets: what `details` holds.
///
/// - 400 bad_request
/// - 401 not_signed_in, wrong_credentials, session_ended, bad_signature
/// - 403 not_allowed, demo_account_read_only, demo_off
/// - 404 not_found
/// - 409 conflict (current: the object as it is now, where there is one), wrong_state (state), email_taken, last_admin, too_many_open (max),
/// too_many_photos (max), conversation_closed, conversation_full (max), taken_by_other (by: a name in both languages), fee_changed (fee_fils),
/// unit_not_fit (why: skill, off_duty or inactive), unit_busy (booking_code), would_break_booking (booking_code), plan_outdated, already_sped_up
/// - 413 too_large (max_bytes)
/// - 415 wrong_media (allowed: a list)
/// - 422 invalid (the `fields`), photo_unreadable
/// - 429 too_many_requests (retry_after: seconds)
/// - 500 internal
/// - 503 speech_off, speech_failed, demo_building, busy (retry_after), database_down
/// These are only seen in `ToolCall.error_code`, because the agent turns them into words: outside_area, service_off, no_unit, slot_taken (windows),
/// quote_expired, quote_superseded, quote_not_shown, reschedule_limit (max), safety_hold (kind).
enum ProblemCode {
  badRequest('bad_request'),
  notSignedIn('not_signed_in'),
  wrongCredentials('wrong_credentials'),
  sessionEnded('session_ended'),
  badSignature('bad_signature'),
  notAllowed('not_allowed'),
  demoAccountReadOnly('demo_account_read_only'),
  demoOff('demo_off'),
  notFound('not_found'),
  conflict('conflict'),
  wrongState('wrong_state'),
  emailTaken('email_taken'),
  lastAdmin('last_admin'),
  tooManyOpen('too_many_open'),
  tooManyPhotos('too_many_photos'),
  conversationClosed('conversation_closed'),
  conversationFull('conversation_full'),
  takenByOther('taken_by_other'),
  quoteExpired('quote_expired'),
  quoteSuperseded('quote_superseded'),
  quoteNotShown('quote_not_shown'),
  slotTaken('slot_taken'),
  noUnit('no_unit'),
  serviceOff('service_off'),
  feeChanged('fee_changed'),
  rescheduleLimit('reschedule_limit'),
  unitNotFit('unit_not_fit'),
  unitBusy('unit_busy'),
  wouldBreakBooking('would_break_booking'),
  planOutdated('plan_outdated'),
  safetyHold('safety_hold'),
  alreadySpedUp('already_sped_up'),
  tooLarge('too_large'),
  wrongMedia('wrong_media'),
  invalid('invalid'),
  outsideArea('outside_area'),
  photoUnreadable('photo_unreadable'),
  tooManyRequests('too_many_requests'),
  internal('internal'),
  speechOff('speech_off'),
  speechFailed('speech_failed'),
  demoBuilding('demo_building'),
  busy('busy'),
  databaseDown('database_down'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ProblemCode read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Language {
  en('en'),
  ar('ar'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Language read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Role {
  customer('customer'),
  technician('technician'),
  dispatcher('dispatcher'),
  admin('admin'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Role read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ClientKind {
  web('web'),
  native('native'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ClientKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Category {
  ac('ac'),
  plumbing('plumbing'),
  electrical('electrical'),
  handyman('handyman'),
  roadside('roadside'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Category read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Skill {
  ac('ac'),
  plumbing('plumbing'),
  electrical('electrical'),
  handyman('handyman'),
  tow('tow'),
  battery('battery'),
  tyre('tyre'),
  fuel('fuel'),
  lockout('lockout'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Skill read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum UnitKind {
  technician('technician'),
  towTruck('tow_truck'),
  roadVan('road_van'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static UnitKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum BookingState {
  confirmed('confirmed'),
  assigned('assigned'),
  accepted('accepted'),
  enRoute('en_route'),
  arrived('arrived'),
  working('working'),
  done('done'),
  notDone('not_done'),
  cancelled('cancelled'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static BookingState read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// urgent: as soon as possible. scheduled: arrival within a window of two hours
enum BookingKind {
  urgent('urgent'),
  scheduled('scheduled'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static BookingKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum EmergencyKind {
  fire('fire'),
  gas('gas'),
  medical('medical'),
  crime('crime'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static EmergencyKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum EndReason {
  customerChangedMind('customer_changed_mind'),
  customerFoundOther('customer_found_other'),
  customerAbsent('customer_absent'),
  noAccess('no_access'),
  needsParts('needs_parts'),
  unsafe('unsafe'),
  noCapacity('no_capacity'),
  duplicate('duplicate'),
  stale('stale'),
  other('other');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static EndReason read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Slot {
  service('service'),
  place('place'),
  destination('destination'),
  when('when'),
  confirmation('confirmation'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Slot read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum AgentState {
  idle('idle'),
  thinking('thinking'),
  speaking('speaking'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static AgentState read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// Why a person has to look. emergency: somebody may be in danger. asked: the customer wants a person. not_understood: the agent did not understand
/// twice in a row. agent_failed: the agent could not answer. no_unit: nobody can come. needs_decision: something that only a dispatcher may do,
/// such as cancelling after the arrival, or a complaint.
enum HumanReason {
  emergency('emergency'),
  asked('asked'),
  notUnderstood('not_understood'),
  agentFailed('agent_failed'),
  noUnit('no_unit'),
  needsDecision('needs_decision'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static HumanReason read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Author {
  customer('customer'),
  agent('agent'),
  dispatcher('dispatcher'),
  system('system'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Author read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum MessageKind {
  text('text'),
  photo('photo'),
  location('location'),
  confirm('confirm'),
  decline('decline'),
  safe('safe'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static MessageKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum InputMode {
  typed('typed'),
  voice('voice'),
  voiceNote('voice_note'),
  button('button'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static InputMode read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// Each thing is told once: a booking that is cancelled or moved gets no `released` as well. Under `x-details`: what `details` holds, always all of
/// it. Customers get no `released`, and for them every `note` is null.
enum BookingEventKind {
  confirmed('confirmed'),
  assigned('assigned'),
  released('released'),
  accepted('accepted'),
  enRoute('en_route'),
  arrived('arrived'),
  working('working'),
  done('done'),
  notDone('not_done'),
  cancelled('cancelled'),
  rescheduled('rescheduled'),
  changed('changed'),
  spedUp('sped_up'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static BookingEventKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// accept: assigned to accepted. decline (reason): assigned back to confirmed. depart: accepted to en_route, at most 90 minutes before the window.
/// arrive: en_route to arrived. start: arrived to working. finish: working to done, needs a photo or a note. fail (end_reason): arrived or working
/// to not_done. release (reason): accepted or en_route back to confirmed, for a breakdown.
enum JobStep {
  accept('accept'),
  decline('decline'),
  depart('depart'),
  arrive('arrive'),
  start('start'),
  finish('finish'),
  fail('fail'),
  release('release'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static JobStep read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// free: on duty without a job in progress. offered: has a job to accept. driving, at_customer: on a job
enum UnitActivity {
  free('free'),
  offered('offered'),
  driving('driving'),
  atCustomer('at_customer'),
  off('off'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static UnitActivity read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

/// Under `x-details`: what `details` holds, always all of it
enum ActivityAction {
  userCreated('user_created'),
  userRoleChanged('user_role_changed'),
  userDisabled('user_disabled'),
  userEnabled('user_enabled'),
  serviceChanged('service_changed'),
  unitOff('unit_off'),
  unitOn('unit_on'),
  unitAssigned('unit_assigned'),
  planApplied('plan_applied'),
  bookingCancelled('booking_cancelled'),
  stepForTechnician('step_for_technician'),
  conversationTaken('conversation_taken'),
  conversationReturned('conversation_returned'),
  emergencyCleared('emergency_cleared'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ActivityAction read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum FieldProblemCode {
  missing('missing'),
  unknown('unknown'),
  wrongType('wrong_type'),
  wrongFormat('wrong_format'),
  tooShort('too_short'),
  tooLong('too_long'),
  tooSmall('too_small'),
  tooLarge('too_large'),
  notListed('not_listed'),
  taken('taken'),
  wrong('wrong'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static FieldProblemCode read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum HealthStatus {
  ok('ok'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static HealthStatus read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum HealthDemo {
  off('off'),
  building('building'),
  ready('ready'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static HealthDemo read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum EmergencyNumberKind {
  police('police'),
  ambulance('ambulance'),
  civilDefence('civil_defence'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static EmergencyNumberKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum Brain {
  rules('rules'),
  claude('claude'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static Brain read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum SafetyState {
  clear('clear'),
  emergency('emergency'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static SafetyState read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ConversationStatus {
  open('open'),
  closed('closed'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ConversationStatus read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ConversationHandler {
  agent('agent'),
  dispatcher('dispatcher'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ConversationHandler read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ConversationChannel {
  app('app'),
  whatsapp('whatsapp'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ConversationChannel read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ConversationOutcome {
  booked('booked'),
  rescheduled('rescheduled'),
  cancelled('cancelled'),
  answered('answered'),
  emergency('emergency'),
  abandoned('abandoned'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ConversationOutcome read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum PhotoPurpose {
  problem('problem'),
  proof('proof'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static PhotoPurpose read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum SuggestionKind {
  text('text'),
  confirm('confirm'),
  decline('decline'),
  safe('safe'),
  pin('pin'),
  photo('photo'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static SuggestionKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum PriceLineCode {
  callOut('call_out'),
  work('work'),
  distance('distance'),
  afterHours('after_hours'),
  urgency('urgency'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static PriceLineCode read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum QuotePurpose {
  new_('new'),
  reschedule('reschedule'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static QuotePurpose read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum FindingConfidence {
  low('low'),
  medium('medium'),
  high('high'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static FindingConfidence read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum HandoverState {
  asked('asked'),
  joined('joined'),
  left('left'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static HandoverState read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum CardType {
  quote('quote'),
  booking('booking'),
  emergency('emergency'),
  finding('finding'),
  handover('handover'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static CardType read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum RiskLevel {
  ok('ok'),
  atRisk('at_risk'),
  late('late'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static RiskLevel read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum BookingEventActor {
  customer('customer'),
  agent('agent'),
  dispatcher('dispatcher'),
  technician('technician'),
  system('system'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static BookingEventActor read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum UnitDuty {
  on('on'),
  off('off'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static UnitDuty read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum CandidateWhyNot {
  offDuty('off_duty'),
  busy('busy'),
  wouldBreakBooking('would_break_booking'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static CandidateWhyNot read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum AlertKind {
  emergency('emergency'),
  needsHuman('needs_human'),
  late('late'),
  noUnit('no_unit'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static AlertKind read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum SimulateWhatsappRequestType {
  text('text'),
  location('location'),
  button('button'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static SimulateWhatsappRequestType read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ListConversationsNeeds {
  human('human'),
  emergency('emergency'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ListConversationsNeeds read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

enum ListBookingsSort {
  windowDesc('window_desc'),
  windowAsc('window_asc'),
  dueAsc('due_asc'),

  /// A word that this version of the app does not know yet.
  other('');

  const new(this.code);

  /// The word in the contract.
  final String code;

  static ListBookingsSort read(Object? code) => values.firstWhere((value) => value.code == code, orElse: () => other);
}

final class FieldProblem extends Model {
  const new({
    required this.path,
    required this.code,
    required this.message,
  });

  factory fromJson(Json json) => FieldProblem(
    path: json['path']! as String,
    code: FieldProblemCode.read(json['code']),
    message: json['message']! as String,
  );

  /// JSON pointer into the body, or the name of a parameter
  final String path;
  final FieldProblemCode code;
  final String message;

  Json toJson() => {
    'path': path,
    'code': code.code,
    'message': message,
  };

  @override
  List<Object?> get values => [path, code, message];
}

final class Problem extends Model {
  const new({
    required this.status,
    required this.code,
    required this.title,
    required this.details,
    required this.fields,
    required this.requestId,
  });

  factory fromJson(Json json) => Problem(
    status: readInt(json['status']),
    code: ProblemCode.read(json['code']),
    title: json['title']! as String,
    details: json['details']! as Json,
    fields: readList(json['fields'], (it) => FieldProblem.fromJson(it as Json)),
    requestId: json['request_id'] as String?,
  );

  final int status;
  final ProblemCode code;

  /// An English sentence for developers
  final String title;

  /// What the caller needs to go on, for example `state`, `fee_fils`, `retry_after`, `by`
  final Json details;
  final List<FieldProblem> fields;
  final String? requestId;

  Json toJson() => {
    'status': status,
    'code': code.code,
    'title': title,
    'details': details,
    'fields': [for (final it in fields) it.toJson()],
    'request_id': requestId,
  };

  @override
  List<Object?> get values => [status, code, title, details, fields, requestId];
}

final class LocalText extends Model {
  const new({
    required this.en,
    required this.ar,
  });

  factory fromJson(Json json) => LocalText(
    en: json['en']! as String,
    ar: json['ar']! as String,
  );

  final String en;
  final String ar;

  Json toJson() => {
    'en': en,
    'ar': ar,
  };

  @override
  List<Object?> get values => [en, ar];
}

final class Point extends Model {
  const new({
    required this.lat,
    required this.lng,
  });

  factory fromJson(Json json) => Point(
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
  );

  final double lat;
  final double lng;

  Json toJson() => {
    'lat': lat,
    'lng': lng,
  };

  @override
  List<Object?> get values => [lat, lng];
}

final class Health extends Model {
  const new({
    required this.status,
    required this.database,
    required this.demo,
    required this.version,
  });

  factory fromJson(Json json) => Health(
    status: HealthStatus.read(json['status']),
    database: json['database']! as bool,
    demo: HealthDemo.read(json['demo']),
    version: json['version']! as String,
  );

  final HealthStatus status;
  final bool database;
  final HealthDemo demo;
  final String version;

  Json toJson() => {
    'status': status.code,
    'database': database,
    'demo': demo.code,
    'version': version,
  };

  @override
  List<Object?> get values => [status, database, demo, version];
}

final class EmergencyNumber extends Model {
  const new({
    required this.kind,
    required this.number,
    required this.name,
  });

  factory fromJson(Json json) => EmergencyNumber(
    kind: EmergencyNumberKind.read(json['kind']),
    number: json['number']! as String,
    name: LocalText.fromJson(json['name']! as Json),
  );

  final EmergencyNumberKind kind;
  final String number;
  final LocalText name;

  Json toJson() => {
    'kind': kind.code,
    'number': number,
    'name': name.toJson(),
  };

  @override
  List<Object?> get values => [kind, number, name];
}

final class Config extends Model {
  const new({
    required this.company,
    required this.demo,
    required this.demoReady,
    required this.brain,
    required this.voiceNotes,
    required this.now,
    required this.today,
    required this.utcOffsetMin,
    required this.live,
    required this.emergencyNumbers,
  });

  factory fromJson(Json json) => Config(
    company: LocalText.fromJson(json['company']! as Json),
    demo: json['demo']! as bool,
    demoReady: json['demo_ready']! as bool,
    brain: Brain.read(json['brain']),
    voiceNotes: json['voice_notes']! as bool,
    now: readInstant(json['now']),
    today: readDay(json['today']),
    utcOffsetMin: readInt(json['utc_offset_min']),
    live: LiveNumbers.fromJson(json['live']! as Json),
    emergencyNumbers: readList(json['emergency_numbers'], (it) => EmergencyNumber.fromJson(it as Json)),
  );

  final LocalText company;

  /// One-click sign-in and the simulation are on
  final bool demo;

  /// False while the made-up company is being prepared
  final bool demoReady;

  /// Who answers in new conversations
  final Brain brain;

  /// Whether recordings can be turned into text on the server
  final bool voiceNotes;
  final DateTime now;

  /// The day in Dubai
  final DateTime today;
  final int utcOffsetMin;
  final LiveNumbers live;
  final List<EmergencyNumber> emergencyNumbers;

  Json toJson() => {
    'company': company.toJson(),
    'demo': demo,
    'demo_ready': demoReady,
    'brain': brain.code,
    'voice_notes': voiceNotes,
    'now': now.toIso8601String(),
    'today': writeDay(today)!,
    'utc_offset_min': utcOffsetMin,
    'live': live.toJson(),
    'emergency_numbers': [for (final it in emergencyNumbers) it.toJson()],
  };

  @override
  List<Object?> get values => [company, demo, demoReady, brain, voiceNotes, now, today, utcOffsetMin, live, emergencyNumbers];
}

/// For the first page. At most a minute old, and null while they are not known
final class LiveNumbers extends Model {
  const new({
    required this.unitsOnDuty,
    required this.conversationsOpen,
  });

  factory fromJson(Json json) => LiveNumbers(
    unitsOnDuty: maybe(json['units_on_duty'], readInt),
    conversationsOpen: maybe(json['conversations_open'], readInt),
  );

  final int? unitsOnDuty;
  final int? conversationsOpen;

  Json toJson() => {
    'units_on_duty': unitsOnDuty,
    'conversations_open': conversationsOpen,
  };

  @override
  List<Object?> get values => [unitsOnDuty, conversationsOpen];
}

final class Area extends Model {
  const new({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  factory fromJson(Json json) => Area(
    id: json['id']! as String,
    name: LocalText.fromJson(json['name']! as Json),
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
  );

  final String id;
  final LocalText name;
  final double lat;
  final double lng;

  Json toJson() => {
    'id': id,
    'name': name.toJson(),
    'lat': lat,
    'lng': lng,
  };

  @override
  List<Object?> get values => [id, name, lat, lng];
}

final class Landmark extends Model {
  const new({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.areaId,
  });

  factory fromJson(Json json) => Landmark(
    id: json['id']! as String,
    name: LocalText.fromJson(json['name']! as Json),
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    areaId: json['area_id']! as String,
  );

  final String id;
  final LocalText name;
  final double lat;
  final double lng;
  final String areaId;

  Json toJson() => {
    'id': id,
    'name': name.toJson(),
    'lat': lat,
    'lng': lng,
    'area_id': areaId,
  };

  @override
  List<Object?> get values => [id, name, lat, lng, areaId];
}

final class Places extends Model {
  const new({
    required this.areas,
    required this.landmarks,
    required this.hubs,
  });

  factory fromJson(Json json) => Places(
    areas: readList(json['areas'], (it) => Area.fromJson(it as Json)),
    landmarks: readList(json['landmarks'], (it) => Landmark.fromJson(it as Json)),
    hubs: readList(json['hubs'], (it) => Area.fromJson(it as Json)),
  );

  final List<Area> areas;
  final List<Landmark> landmarks;
  final List<Area> hubs;

  Json toJson() => {
    'areas': [for (final it in areas) it.toJson()],
    'landmarks': [for (final it in landmarks) it.toJson()],
    'hubs': [for (final it in hubs) it.toJson()],
  };

  @override
  List<Object?> get values => [areas, landmarks, hubs];
}

final class Service extends Model implements Versioned {
  const new({
    required this.code,
    required this.category,
    required this.skill,
    required this.name,
    required this.description,
    required this.priceFils,
    required this.fromFils,
    required this.durationMin,
    required this.urgent,
    required this.scheduled,
    required this.needsDestination,
    required this.active,
    required this.version,
  });

  factory fromJson(Json json) => Service(
    code: json['code']! as String,
    category: Category.read(json['category']),
    skill: Skill.read(json['skill']),
    name: LocalText.fromJson(json['name']! as Json),
    description: LocalText.fromJson(json['description']! as Json),
    priceFils: readInt(json['price_fils']),
    fromFils: readInt(json['from_fils']),
    durationMin: readInt(json['duration_min']),
    urgent: json['urgent']! as bool,
    scheduled: json['scheduled']! as bool,
    needsDestination: json['needs_destination']! as bool,
    active: json['active']! as bool,
    version: readInt(json['version']),
  );

  final String code;
  final Category category;
  final Skill skill;
  final LocalText name;
  final LocalText description;

  /// The work, VAT included
  final int priceFils;

  /// The least that a customer pays: work and call-out
  final int fromFils;
  final int durationMin;

  /// Can be asked for now
  final bool urgent;

  /// Can be booked for a window
  final bool scheduled;

  /// A tow needs to know where to
  final bool needsDestination;
  final bool active;
  final int version;

  Json toJson() => {
    'code': code,
    'category': category.code,
    'skill': skill.code,
    'name': name.toJson(),
    'description': description.toJson(),
    'price_fils': priceFils,
    'from_fils': fromFils,
    'duration_min': durationMin,
    'urgent': urgent,
    'scheduled': scheduled,
    'needs_destination': needsDestination,
    'active': active,
    'version': version,
  };

  @override
  List<Object?> get values => [code, category, skill, name, description, priceFils, fromFils, durationMin, urgent, scheduled, needsDestination, active, version];
}

final class ServiceList extends Model {
  const new({
    required this.items,
  });

  factory fromJson(Json json) => ServiceList(
    items: readList(json['items'], (it) => Service.fromJson(it as Json)),
  );

  final List<Service> items;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
  };

  @override
  List<Object?> get values => [items];
}

final class ServiceRef extends Model {
  const new({
    required this.code,
    required this.category,
    required this.name,
  });

  factory fromJson(Json json) => ServiceRef(
    code: json['code']! as String,
    category: Category.read(json['category']),
    name: LocalText.fromJson(json['name']! as Json),
  );

  final String code;
  final Category category;
  final LocalText name;

  Json toJson() => {
    'code': code,
    'category': category.code,
    'name': name.toJson(),
  };

  @override
  List<Object?> get values => [code, category, name];
}

final class UpdateServiceRequest extends Model implements Versioned {
  const new({
    required this.version,
    this.priceFils,
    this.durationMin,
    this.active,
  });

  factory fromJson(Json json) => UpdateServiceRequest(
    version: readInt(json['version']),
    priceFils: maybe(json['price_fils'], readInt),
    durationMin: maybe(json['duration_min'], readInt),
    active: json['active'] as bool?,
  );

  final int version;
  final int? priceFils;
  final int? durationMin;
  final bool? active;

  Json toJson() => {
    'version': version,
    'price_fils': ?priceFils,
    'duration_min': ?durationMin,
    'active': ?active,
  };

  @override
  List<Object?> get values => [version, priceFils, durationMin, active];
}

final class RegisterRequest extends Model {
  const new({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.language,
    required this.client,
  });

  factory fromJson(Json json) => RegisterRequest(
    name: json['name']! as String,
    email: json['email']! as String,
    phone: json['phone']! as String,
    password: json['password']! as String,
    language: Language.read(json['language']),
    client: ClientKind.read(json['client']),
  );

  final String name;
  final String email;
  final String phone;
  final String password;
  final Language language;
  final ClientKind client;

  Json toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'password': password,
    'language': language.code,
    'client': client.code,
  };

  @override
  List<Object?> get values => [name, email, phone, password, language, client];
}

final class LoginRequest extends Model {
  const new({
    required this.email,
    required this.password,
    required this.client,
  });

  factory fromJson(Json json) => LoginRequest(
    email: json['email']! as String,
    password: json['password']! as String,
    client: ClientKind.read(json['client']),
  );

  final String email;
  final String password;
  final ClientKind client;

  Json toJson() => {
    'email': email,
    'password': password,
    'client': client.code,
  };

  @override
  List<Object?> get values => [email, password, client];
}

final class DemoSignInRequest extends Model {
  const new({
    required this.role,
    required this.language,
    required this.client,
  });

  factory fromJson(Json json) => DemoSignInRequest(
    role: Role.read(json['role']),
    language: Language.read(json['language']),
    client: ClientKind.read(json['client']),
  );

  final Role role;
  final Language language;
  final ClientKind client;

  Json toJson() => {
    'role': role.code,
    'language': language.code,
    'client': client.code,
  };

  @override
  List<Object?> get values => [role, language, client];
}

final class RefreshRequest extends Model {
  const new({
    this.refreshToken,
  });

  factory fromJson(Json json) => RefreshRequest(
    refreshToken: json['refresh_token'] as String?,
  );

  /// Only from an app on a phone
  final String? refreshToken;

  Json toJson() => {
    'refresh_token': ?refreshToken,
  };

  @override
  List<Object?> get values => [refreshToken];
}

final class UnitRef extends Model {
  const new({
    required this.id,
    required this.code,
    required this.kind,
    required this.name,
    required this.vehicle,
    required this.plate,
  });

  factory fromJson(Json json) => UnitRef(
    id: json['id']! as String,
    code: json['code']! as String,
    kind: UnitKind.read(json['kind']),
    name: LocalText.fromJson(json['name']! as Json),
    vehicle: LocalText.fromJson(json['vehicle']! as Json),
    plate: json['plate']! as String,
  );

  final String id;
  final String code;
  final UnitKind kind;
  final LocalText name;
  final LocalText vehicle;

  /// Made up: the number begins with a zero, so it belongs to nobody
  final String plate;

  Json toJson() => {
    'id': id,
    'code': code,
    'kind': kind.code,
    'name': name.toJson(),
    'vehicle': vehicle.toJson(),
    'plate': plate,
  };

  @override
  List<Object?> get values => [id, code, kind, name, vehicle, plate];
}

final class Me extends Model implements Listed {
  const new({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.language,
    required this.sharedDemo,
    required this.guest,
    required this.unit,
    required this.version,
  });

  factory fromJson(Json json) => Me(
    id: json['id']! as String,
    role: Role.read(json['role']),
    name: LocalText.fromJson(json['name']! as Json),
    email: json['email']! as String,
    phone: json['phone'] as String?,
    language: Language.read(json['language']),
    sharedDemo: json['shared_demo']! as bool,
    guest: json['guest']! as bool,
    unit: maybe(json['unit'], (it) => UnitRef.fromJson(it as Json)),
    version: readInt(json['version']),
  );

  final String id;
  final Role role;
  final LocalText name;
  final String email;
  final String? phone;
  final Language language;

  /// An account that all visitors share. It cannot be changed
  final bool sharedDemo;

  /// A demo customer made for this visitor
  final bool guest;
  final UnitRef? unit;
  final int version;

  Json toJson() => {
    'id': id,
    'role': role.code,
    'name': name.toJson(),
    'email': email,
    'phone': phone,
    'language': language.code,
    'shared_demo': sharedDemo,
    'guest': guest,
    'unit': unit?.toJson(),
    'version': version,
  };

  @override
  List<Object?> get values => [id, role, name, email, phone, language, sharedDemo, guest, unit, version];
}

final class SignedIn extends Model {
  const new({
    required this.accessToken,
    required this.expiresIn,
    required this.refreshToken,
    required this.user,
  });

  factory fromJson(Json json) => SignedIn(
    accessToken: json['access_token']! as String,
    expiresIn: readInt(json['expires_in']),
    refreshToken: json['refresh_token'] as String?,
    user: Me.fromJson(json['user']! as Json),
  );

  final String accessToken;

  /// Seconds
  final int expiresIn;

  /// Only for `client: native`
  final String? refreshToken;
  final Me user;

  Json toJson() => {
    'access_token': accessToken,
    'expires_in': expiresIn,
    'refresh_token': refreshToken,
    'user': user.toJson(),
  };

  @override
  List<Object?> get values => [accessToken, expiresIn, refreshToken, user];
}

final class UpdateMeRequest extends Model {
  const new({
    this.name,
    this.phone,
    this.language,
  });

  factory fromJson(Json json) => UpdateMeRequest(
    name: json['name'] as String?,
    phone: json['phone'] as String?,
    language: maybe(json['language'], Language.read),
  );

  final String? name;
  final String? phone;
  final Language? language;

  Json toJson() => {
    'name': ?name,
    'phone': ?phone,
    'language': ?language?.code,
  };

  @override
  List<Object?> get values => [name, phone, language];
}

final class SocketToken extends Model {
  const new({
    required this.token,
    required this.expiresIn,
    required this.url,
  });

  factory fromJson(Json json) => SocketToken(
    token: json['token']! as String,
    expiresIn: readInt(json['expires_in']),
    url: json['url']! as String,
  );

  final String token;
  final int expiresIn;

  /// Without the query; the app adds `?vsn=2.0.0`
  final String url;

  Json toJson() => {
    'token': token,
    'expires_in': expiresIn,
    'url': url,
  };

  @override
  List<Object?> get values => [token, expiresIn, url];
}

final class Person extends Model {
  const new({
    required this.id,
    required this.name,
    required this.phone,
  });

  factory fromJson(Json json) => Person(
    id: json['id']! as String,
    name: LocalText.fromJson(json['name']! as Json),
    phone: json['phone'] as String?,
  );

  final String id;
  final LocalText name;
  final String? phone;

  Json toJson() => {
    'id': id,
    'name': name.toJson(),
    'phone': phone,
  };

  @override
  List<Object?> get values => [id, name, phone];
}

/// A point in a community. `exact` says that it is a pin or a landmark and not just the middle of the community
final class Place extends Model {
  const new({
    required this.areaId,
    required this.area,
    required this.lat,
    required this.lng,
    required this.exact,
    required this.label,
  });

  factory fromJson(Json json) => Place(
    areaId: json['area_id']! as String,
    area: LocalText.fromJson(json['area']! as Json),
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    exact: json['exact']! as bool,
    label: maybe(json['label'], (it) => LocalText.fromJson(it as Json)),
  );

  final String areaId;
  final LocalText area;
  final double lat;
  final double lng;
  final bool exact;

  /// The landmark
  final LocalText? label;

  Json toJson() => {
    'area_id': areaId,
    'area': area.toJson(),
    'lat': lat,
    'lng': lng,
    'exact': exact,
    'label': label?.toJson(),
  };

  @override
  List<Object?> get values => [areaId, area, lat, lng, exact, label];
}

/// What the agent has understood about the time. `urgent` has nothing else. For `scheduled`, `day`, `from_min` and `to_min` (minutes since
/// midnight) are the wish, and `window_start` and `window_end` the window once it is chosen.
final class When extends Model {
  const new({
    required this.kind,
    required this.day,
    required this.fromMin,
    required this.toMin,
    required this.windowStart,
    required this.windowEnd,
  });

  factory fromJson(Json json) => When(
    kind: BookingKind.read(json['kind']),
    day: maybe(json['day'], readDay),
    fromMin: maybe(json['from_min'], readInt),
    toMin: maybe(json['to_min'], readInt),
    windowStart: maybe(json['window_start'], readInstant),
    windowEnd: maybe(json['window_end'], readInstant),
  );

  final BookingKind kind;
  final DateTime? day;
  final int? fromMin;
  final int? toMin;
  final DateTime? windowStart;
  final DateTime? windowEnd;

  Json toJson() => {
    'kind': kind.code,
    'day': writeDay(day),
    'from_min': fromMin,
    'to_min': toMin,
    'window_start': windowStart?.toIso8601String(),
    'window_end': windowEnd?.toIso8601String(),
  };

  @override
  List<Object?> get values => [kind, day, fromMin, toMin, windowStart, windowEnd];
}

/// What the agent knows so far. The app shows it as a strip that fills up while the customer speaks
final class Understood extends Model {
  const new({
    required this.service,
    required this.place,
    required this.destination,
    required this.when,
    required this.missing,
  });

  factory fromJson(Json json) => Understood(
    service: maybe(json['service'], (it) => ServiceRef.fromJson(it as Json)),
    place: maybe(json['place'], (it) => Place.fromJson(it as Json)),
    destination: maybe(json['destination'], (it) => Place.fromJson(it as Json)),
    when: maybe(json['when'], (it) => When.fromJson(it as Json)),
    missing: readList(json['missing'], Slot.read),
  );

  final ServiceRef? service;
  final Place? place;
  final Place? destination;
  final When? when;

  /// In the order in which the agent asks
  final List<Slot> missing;

  Json toJson() => {
    'service': service?.toJson(),
    'place': place?.toJson(),
    'destination': destination?.toJson(),
    'when': when?.toJson(),
    'missing': [for (final it in missing) it.code],
  };

  @override
  List<Object?> get values => [service, place, destination, when, missing];
}

final class Safety extends Model {
  const new({
    required this.state,
    required this.kind,
    required this.since,
  });

  factory fromJson(Json json) => Safety(
    state: SafetyState.read(json['state']),
    kind: maybe(json['kind'], EmergencyKind.read),
    since: maybe(json['since'], readInstant),
  );

  final SafetyState state;
  final EmergencyKind? kind;
  final DateTime? since;

  Json toJson() => {
    'state': state.code,
    'kind': kind?.code,
    'since': since?.toIso8601String(),
  };

  @override
  List<Object?> get values => [state, kind, since];
}

final class LastMessage extends Model {
  const new({
    required this.author,
    required this.text,
    required this.altText,
    required this.language,
    required this.at,
  });

  factory fromJson(Json json) => LastMessage(
    author: Author.read(json['author']),
    text: json['text']! as String,
    altText: json['alt_text'] as String?,
    language: Language.read(json['language']),
    at: readInstant(json['at']),
  );

  final Author author;
  final String text;
  final String? altText;
  final Language language;
  final DateTime at;

  Json toJson() => {
    'author': author.code,
    'text': text,
    'alt_text': altText,
    'language': language.code,
    'at': at.toIso8601String(),
  };

  @override
  List<Object?> get values => [author, text, altText, language, at];
}

final class BookingRef extends Model {
  const new({
    required this.id,
    required this.code,
    required this.state,
  });

  factory fromJson(Json json) => BookingRef(
    id: json['id']! as String,
    code: json['code']! as String,
    state: BookingState.read(json['state']),
  );

  final String id;
  final String code;
  final BookingState state;

  Json toJson() => {
    'id': id,
    'code': code,
    'state': state.code,
  };

  @override
  List<Object?> get values => [id, code, state];
}

final class Stroke extends Model {
  const new({
    required this.by,
    required this.size,
  });

  factory fromJson(Json json) => Stroke(
    by: Author.read(json['by']),
    size: readInt(json['size']),
  );

  final Author by;

  /// By the length of the text: up to 12, 40, 90, 180 characters, longer
  final int size;

  Json toJson() => {
    'by': by.code,
    'size': size,
  };

  @override
  List<Object?> get values => [by, size];
}

final class Conversation extends Model implements Listed {
  const new({
    required this.id,
    required this.status,
    required this.handler,
    required this.brain,
    required this.channel,
    required this.language,
    required this.customer,
    required this.dispatcher,
    required this.needsHuman,
    required this.needsHumanReason,
    required this.safety,
    required this.understood,
    required this.openQuoteId,
    required this.agentState,
    required this.booking,
    required this.outcome,
    required this.summary,
    required this.takeovers,
    required this.simulated,
    required this.lastSeq,
    required this.lastMessage,
    required this.voiceprint,
    required this.startedAt,
    required this.lastMessageAt,
    required this.closedAt,
    required this.version,
  });

  factory fromJson(Json json) => Conversation(
    id: json['id']! as String,
    status: ConversationStatus.read(json['status']),
    handler: ConversationHandler.read(json['handler']),
    brain: Brain.read(json['brain']),
    channel: ConversationChannel.read(json['channel']),
    language: Language.read(json['language']),
    customer: Person.fromJson(json['customer']! as Json),
    dispatcher: maybe(json['dispatcher'], (it) => Person.fromJson(it as Json)),
    needsHuman: json['needs_human']! as bool,
    needsHumanReason: maybe(json['needs_human_reason'], HumanReason.read),
    safety: Safety.fromJson(json['safety']! as Json),
    understood: Understood.fromJson(json['understood']! as Json),
    openQuoteId: json['open_quote_id'] as String?,
    agentState: AgentState.read(json['agent_state']),
    booking: maybe(json['booking'], (it) => BookingRef.fromJson(it as Json)),
    outcome: maybe(json['outcome'], ConversationOutcome.read),
    summary: maybe(json['summary'], (it) => LocalText.fromJson(it as Json)),
    takeovers: readInt(json['takeovers']),
    simulated: json['simulated']! as bool,
    lastSeq: readInt(json['last_seq']),
    lastMessage: maybe(json['last_message'], (it) => LastMessage.fromJson(it as Json)),
    voiceprint: readList(json['voiceprint'], (it) => Stroke.fromJson(it as Json)),
    startedAt: readInstant(json['started_at']),
    lastMessageAt: readInstant(json['last_message_at']),
    closedAt: maybe(json['closed_at'], readInstant),
    version: readInt(json['version']),
  );

  final String id;
  final ConversationStatus status;
  final ConversationHandler handler;
  final Brain brain;
  final ConversationChannel channel;
  final Language language;
  final Person customer;

  /// Who has taken over. Their phone number is always null
  final Person? dispatcher;
  final bool needsHuman;
  final HumanReason? needsHumanReason;
  final Safety safety;
  final Understood understood;

  /// The only quote that can be confirmed now. Older cards show no button
  final String? openQuoteId;
  final AgentState agentState;

  /// The newest booking of this conversation
  final BookingRef? booking;
  final ConversationOutcome? outcome;
  final LocalText? summary;
  final int takeovers;

  /// The customer is part of the demo
  final bool simulated;
  final int lastSeq;
  final LastMessage? lastMessage;

  /// The last 32 messages, the oldest first, as strokes for a small picture of who spoke how much
  final List<Stroke> voiceprint;
  final DateTime startedAt;
  final DateTime lastMessageAt;
  final DateTime? closedAt;
  final int version;

  Json toJson() => {
    'id': id,
    'status': status.code,
    'handler': handler.code,
    'brain': brain.code,
    'channel': channel.code,
    'language': language.code,
    'customer': customer.toJson(),
    'dispatcher': dispatcher?.toJson(),
    'needs_human': needsHuman,
    'needs_human_reason': needsHumanReason?.code,
    'safety': safety.toJson(),
    'understood': understood.toJson(),
    'open_quote_id': openQuoteId,
    'agent_state': agentState.code,
    'booking': booking?.toJson(),
    'outcome': outcome?.code,
    'summary': summary?.toJson(),
    'takeovers': takeovers,
    'simulated': simulated,
    'last_seq': lastSeq,
    'last_message': lastMessage?.toJson(),
    'voiceprint': [for (final it in voiceprint) it.toJson()],
    'started_at': startedAt.toIso8601String(),
    'last_message_at': lastMessageAt.toIso8601String(),
    'closed_at': closedAt?.toIso8601String(),
    'version': version,
  };

  @override
  List<Object?> get values => [id, status, handler, brain, channel, language, customer, dispatcher, needsHuman, needsHumanReason, safety, understood, openQuoteId, agentState, booking, outcome, summary, takeovers, simulated, lastSeq, lastMessage, voiceprint, startedAt, lastMessageAt, closedAt, version];
}

final class ConversationPage extends Model {
  const new({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory fromJson(Json json) => ConversationPage(
    items: readList(json['items'], (it) => Conversation.fromJson(it as Json)),
    page: readInt(json['page']),
    limit: readInt(json['limit']),
    total: readInt(json['total']),
  );

  final List<Conversation> items;
  final int page;
  final int limit;
  final int total;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
    'page': page,
    'limit': limit,
    'total': total,
  };

  @override
  List<Object?> get values => [items, page, limit, total];
}

final class ConversationDetail extends Model {
  const new({
    required this.conversation,
    required this.messages,
    required this.hasMore,
    required this.toolCalls,
  });

  factory fromJson(Json json) => ConversationDetail(
    conversation: Conversation.fromJson(json['conversation']! as Json),
    messages: readList(json['messages'], (it) => Message.fromJson(it as Json)),
    hasMore: json['has_more']! as bool,
    toolCalls: readList(json['tool_calls'], (it) => ToolCall.fromJson(it as Json)),
  );

  final Conversation conversation;
  final List<Message> messages;

  /// There are older messages
  final bool hasMore;

  /// The last 200. Empty for customers
  final List<ToolCall> toolCalls;

  Json toJson() => {
    'conversation': conversation.toJson(),
    'messages': [for (final it in messages) it.toJson()],
    'has_more': hasMore,
    'tool_calls': [for (final it in toolCalls) it.toJson()],
  };

  @override
  List<Object?> get values => [conversation, messages, hasMore, toolCalls];
}

final class MessageList extends Model {
  const new({
    required this.conversation,
    required this.messages,
    required this.hasMore,
  });

  factory fromJson(Json json) => MessageList(
    conversation: Conversation.fromJson(json['conversation']! as Json),
    messages: readList(json['messages'], (it) => Message.fromJson(it as Json)),
    hasMore: json['has_more']! as bool,
  );

  final Conversation conversation;
  final List<Message> messages;

  /// There are more in the direction that was asked for
  final bool hasMore;

  Json toJson() => {
    'conversation': conversation.toJson(),
    'messages': [for (final it in messages) it.toJson()],
    'has_more': hasMore,
  };

  @override
  List<Object?> get values => [conversation, messages, hasMore];
}

final class Photo extends Model {
  const new({
    required this.id,
    required this.purpose,
    required this.width,
    required this.height,
  });

  factory fromJson(Json json) => Photo(
    id: json['id']! as String,
    purpose: PhotoPurpose.read(json['purpose']),
    width: readInt(json['width']),
    height: readInt(json['height']),
  );

  final String id;
  final PhotoPurpose purpose;
  final int width;
  final int height;

  Json toJson() => {
    'id': id,
    'purpose': purpose.code,
    'width': width,
    'height': height,
  };

  @override
  List<Object?> get values => [id, purpose, width, height];
}

/// An answer to tap. `text` sends the text; `confirm` and `decline` send that kind with the quote; `safe` sends that kind; `pin` and `photo` open
/// the map or the camera.
final class Suggestion extends Model {
  const new({
    required this.label,
    required this.kind,
    required this.text,
    required this.quoteId,
  });

  factory fromJson(Json json) => Suggestion(
    label: json['label']! as String,
    kind: SuggestionKind.read(json['kind']),
    text: json['text'] as String?,
    quoteId: json['quote_id'] as String?,
  );

  final String label;
  final SuggestionKind kind;
  final String? text;
  final String? quoteId;

  Json toJson() => {
    'label': label,
    'kind': kind.code,
    'text': text,
    'quote_id': quoteId,
  };

  @override
  List<Object?> get values => [label, kind, text, quoteId];
}

final class PriceLine extends Model {
  const new({
    required this.code,
    required this.amountFils,
    required this.quantity,
  });

  factory fromJson(Json json) => PriceLine(
    code: PriceLineCode.read(json['code']),
    amountFils: readInt(json['amount_fils']),
    quantity: maybe(json['quantity'], readInt),
  );

  final PriceLineCode code;
  final int amountFils;

  /// Kilometres for distance, percent for urgency
  final int? quantity;

  Json toJson() => {
    'code': code.code,
    'amount_fils': amountFils,
    'quantity': quantity,
  };

  @override
  List<Object?> get values => [code, amountFils, quantity];
}

final class Quote extends Model {
  const new({
    required this.id,
    required this.purpose,
    required this.bookingCode,
    required this.service,
    required this.kind,
    required this.windowStart,
    required this.windowEnd,
    required this.promiseMin,
    required this.place,
    required this.destination,
    required this.lines,
    required this.totalFils,
    required this.vatFils,
    required this.vatPercent,
    required this.oldTotalFils,
    required this.expiresAt,
  });

  factory fromJson(Json json) => Quote(
    id: json['id']! as String,
    purpose: QuotePurpose.read(json['purpose']),
    bookingCode: json['booking_code'] as String?,
    service: ServiceRef.fromJson(json['service']! as Json),
    kind: BookingKind.read(json['kind']),
    windowStart: readInstant(json['window_start']),
    windowEnd: readInstant(json['window_end']),
    promiseMin: maybe(json['promise_min'], readInt),
    place: Place.fromJson(json['place']! as Json),
    destination: maybe(json['destination'], (it) => Place.fromJson(it as Json)),
    lines: readList(json['lines'], (it) => PriceLine.fromJson(it as Json)),
    totalFils: readInt(json['total_fils']),
    vatFils: readInt(json['vat_fils']),
    vatPercent: readInt(json['vat_percent']),
    oldTotalFils: maybe(json['old_total_fils'], readInt),
    expiresAt: readInstant(json['expires_at']),
  );

  final String id;
  final QuotePurpose purpose;

  /// The booking that would be moved
  final String? bookingCode;
  final ServiceRef service;
  final BookingKind kind;
  final DateTime windowStart;
  final DateTime windowEnd;

  /// Urgent: there within so many minutes after the yes
  final int? promiseMin;
  final Place place;
  final Place? destination;
  final List<PriceLine> lines;

  /// What the customer pays, VAT included
  final int totalFils;

  /// The VAT inside the total
  final int vatFils;
  final int vatPercent;

  /// The price before the booking is moved
  final int? oldTotalFils;
  final DateTime expiresAt;

  Json toJson() => {
    'id': id,
    'purpose': purpose.code,
    'booking_code': bookingCode,
    'service': service.toJson(),
    'kind': kind.code,
    'window_start': windowStart.toIso8601String(),
    'window_end': windowEnd.toIso8601String(),
    'promise_min': promiseMin,
    'place': place.toJson(),
    'destination': destination?.toJson(),
    'lines': [for (final it in lines) it.toJson()],
    'total_fils': totalFils,
    'vat_fils': vatFils,
    'vat_percent': vatPercent,
    'old_total_fils': oldTotalFils,
    'expires_at': expiresAt.toIso8601String(),
  };

  @override
  List<Object?> get values => [id, purpose, bookingCode, service, kind, windowStart, windowEnd, promiseMin, place, destination, lines, totalFils, vatFils, vatPercent, oldTotalFils, expiresAt];
}

/// What Claude sees in a photo. A suggestion that the customer confirms or corrects
final class Finding extends Model {
  const new({
    required this.service,
    required this.confidence,
    required this.seen,
  });

  factory fromJson(Json json) => Finding(
    service: maybe(json['service'], (it) => ServiceRef.fromJson(it as Json)),
    confidence: FindingConfidence.read(json['confidence']),
    seen: json['seen']! as String,
  );

  final ServiceRef? service;
  final FindingConfidence confidence;
  final String seen;

  Json toJson() => {
    'service': service?.toJson(),
    'confidence': confidence.code,
    'seen': seen,
  };

  @override
  List<Object?> get values => [service, confidence, seen];
}

final class Emergency extends Model {
  const new({
    required this.kind,
    required this.numbers,
    required this.advice,
  });

  factory fromJson(Json json) => Emergency(
    kind: EmergencyKind.read(json['kind']),
    numbers: readList(json['numbers'], (it) => EmergencyNumber.fromJson(it as Json)),
    advice: LocalText.fromJson(json['advice']! as Json),
  );

  final EmergencyKind kind;

  /// The one to call first comes first
  final List<EmergencyNumber> numbers;
  final LocalText advice;

  Json toJson() => {
    'kind': kind.code,
    'numbers': [for (final it in numbers) it.toJson()],
    'advice': advice.toJson(),
  };

  @override
  List<Object?> get values => [kind, numbers, advice];
}

final class Handover extends Model {
  const new({
    required this.state,
    required this.name,
  });

  factory fromJson(Json json) => Handover(
    state: HandoverState.read(json['state']),
    name: maybe(json['name'], (it) => LocalText.fromJson(it as Json)),
  );

  final HandoverState state;
  final LocalText? name;

  Json toJson() => {
    'state': state.code,
    'name': name?.toJson(),
  };

  @override
  List<Object?> get values => [state, name];
}

/// What a message shows besides its text. Exactly the field named by `type` is filled
final class MessageCard extends Model {
  const new({
    required this.type,
    required this.quote,
    required this.booking,
    required this.emergency,
    required this.finding,
    required this.handover,
  });

  factory fromJson(Json json) => MessageCard(
    type: CardType.read(json['type']),
    quote: maybe(json['quote'], (it) => Quote.fromJson(it as Json)),
    booking: maybe(json['booking'], (it) => BookingBrief.fromJson(it as Json)),
    emergency: maybe(json['emergency'], (it) => Emergency.fromJson(it as Json)),
    finding: maybe(json['finding'], (it) => Finding.fromJson(it as Json)),
    handover: maybe(json['handover'], (it) => Handover.fromJson(it as Json)),
  );

  final CardType type;
  final Quote? quote;
  final BookingBrief? booking;
  final Emergency? emergency;
  final Finding? finding;
  final Handover? handover;

  Json toJson() => {
    'type': type.code,
    'quote': quote?.toJson(),
    'booking': booking?.toJson(),
    'emergency': emergency?.toJson(),
    'finding': finding?.toJson(),
    'handover': handover?.toJson(),
  };

  @override
  List<Object?> get values => [type, quote, booking, emergency, finding, handover];
}

final class Message extends Model {
  const new({
    required this.id,
    required this.conversationId,
    required this.seq,
    required this.clientId,
    required this.author,
    required this.authorName,
    required this.kind,
    required this.input,
    required this.language,
    required this.text,
    required this.altText,
    required this.card,
    required this.suggestions,
    required this.photos,
    required this.location,
    required this.createdAt,
  });

  factory fromJson(Json json) => Message(
    id: json['id']! as String,
    conversationId: json['conversation_id']! as String,
    seq: readInt(json['seq']),
    clientId: json['client_id'] as String?,
    author: Author.read(json['author']),
    authorName: maybe(json['author_name'], (it) => LocalText.fromJson(it as Json)),
    kind: MessageKind.read(json['kind']),
    input: maybe(json['input'], InputMode.read),
    language: Language.read(json['language']),
    text: json['text']! as String,
    altText: json['alt_text'] as String?,
    card: maybe(json['card'], (it) => MessageCard.fromJson(it as Json)),
    suggestions: readList(json['suggestions'], (it) => Suggestion.fromJson(it as Json)),
    photos: readList(json['photos'], (it) => Photo.fromJson(it as Json)),
    location: maybe(json['location'], (it) => Point.fromJson(it as Json)),
    createdAt: readInstant(json['created_at']),
  );

  final String id;
  final String conversationId;

  /// Counts without gaps in a conversation
  final int seq;
  final String? clientId;
  final Author author;

  /// Only for dispatchers
  final LocalText? authorName;
  final MessageKind kind;

  /// Only for customers
  final InputMode? input;
  final Language language;
  final String text;

  /// The same in the other language, where the server knows it
  final String? altText;
  final MessageCard? card;

  /// Shown only under the last message
  final List<Suggestion> suggestions;
  final List<Photo> photos;
  final Point? location;
  final DateTime createdAt;

  Json toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'seq': seq,
    'client_id': clientId,
    'author': author.code,
    'author_name': authorName?.toJson(),
    'kind': kind.code,
    'input': input?.code,
    'language': language.code,
    'text': text,
    'alt_text': altText,
    'card': card?.toJson(),
    'suggestions': [for (final it in suggestions) it.toJson()],
    'photos': [for (final it in photos) it.toJson()],
    'location': location?.toJson(),
    'created_at': createdAt.toIso8601String(),
  };

  @override
  List<Object?> get values => [id, conversationId, seq, clientId, author, authorName, kind, input, language, text, altText, card, suggestions, photos, location, createdAt];
}

final class ToolCall extends Model {
  const new({
    required this.id,
    required this.conversationId,
    required this.afterSeq,
    required this.position,
    required this.name,
    required this.arguments,
    required this.result,
    required this.ok,
    required this.errorCode,
    required this.durationMs,
    required this.at,
  });

  factory fromJson(Json json) => ToolCall(
    id: json['id']! as String,
    conversationId: json['conversation_id']! as String,
    afterSeq: readInt(json['after_seq']),
    position: readInt(json['position']),
    name: json['name']! as String,
    arguments: json['arguments']! as Json,
    result: json['result']! as Json,
    ok: json['ok']! as bool,
    errorCode: json['error_code'] as String?,
    durationMs: readInt(json['duration_ms']),
    at: readInstant(json['at']),
  );

  final String id;
  final String conversationId;

  /// The message that led to it
  final int afterSeq;
  final int position;
  final String name;
  final Json arguments;
  final Json result;
  final bool ok;
  final String? errorCode;
  final int durationMs;
  final DateTime at;

  Json toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'after_seq': afterSeq,
    'position': position,
    'name': name,
    'arguments': arguments,
    'result': result,
    'ok': ok,
    'error_code': errorCode,
    'duration_ms': durationMs,
    'at': at.toIso8601String(),
  };

  @override
  List<Object?> get values => [id, conversationId, afterSeq, position, name, arguments, result, ok, errorCode, durationMs, at];
}

final class StartConversationRequest extends Model {
  const new({
    required this.language,
    required this.resume,
  });

  factory fromJson(Json json) => StartConversationRequest(
    language: Language.read(json['language']),
    resume: json['resume']! as bool,
  );

  final Language language;
  final bool resume;

  Json toJson() => {
    'language': language.code,
    'resume': resume,
  };

  @override
  List<Object?> get values => [language, resume];
}

final class PinRequest extends Model {
  const new({
    required this.lat,
    required this.lng,
    this.accuracyM,
  });

  factory fromJson(Json json) => PinRequest(
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    accuracyM: maybe(json['accuracy_m'], readInt),
  );

  final double lat;
  final double lng;
  final int? accuracyM;

  Json toJson() => {
    'lat': lat,
    'lng': lng,
    'accuracy_m': ?accuracyM,
  };

  @override
  List<Object?> get values => [lat, lng, accuracyM];
}

/// `text` needs text. `photo` needs photo_ids and may have text. `location` needs location. `confirm` and `decline` need quote_id. `safe` needs
/// nothing: "nobody is in danger any more". `language` is the one that the app is in at this moment. The agent answers in the language of the
/// words; this field decides when they do not tell (a button, a photo, "JVC", "ND-730452").
final class SendMessageRequest extends Model {
  const new({
    required this.clientId,
    required this.kind,
    this.text,
    this.input,
    this.language,
    this.photoIds,
    this.location,
    this.quoteId,
  });

  factory fromJson(Json json) => SendMessageRequest(
    clientId: json['client_id']! as String,
    kind: MessageKind.read(json['kind']),
    text: json['text'] as String?,
    input: maybe(json['input'], InputMode.read),
    language: maybe(json['language'], Language.read),
    photoIds: maybe(json['photo_ids'], (it) => readList(it, (it) => it as String)),
    location: maybe(json['location'], (it) => PinRequest.fromJson(it as Json)),
    quoteId: json['quote_id'] as String?,
  );

  final String clientId;
  final MessageKind kind;
  final String? text;
  final InputMode? input;
  final Language? language;
  final List<String>? photoIds;
  final PinRequest? location;
  final String? quoteId;

  Json toJson() => {
    'client_id': clientId,
    'kind': kind.code,
    'text': ?text,
    'input': ?input?.code,
    'language': ?language?.code,
    'photo_ids': ?photoIds,
    'location': ?location?.toJson(),
    'quote_id': ?quoteId,
  };

  @override
  List<Object?> get values => [clientId, kind, text, input, language, photoIds, location, quoteId];
}

final class TakeOverRequest extends Model {
  const new({
    this.force,
  });

  factory fromJson(Json json) => TakeOverRequest(
    force: json['force'] as bool?,
  );

  /// Take it from a colleague
  final bool? force;

  Json toJson() => {
    'force': ?force,
  };

  @override
  List<Object?> get values => [force];
}

final class HandBackRequest extends Model {
  const new({
    this.note,
  });

  factory fromJson(Json json) => HandBackRequest(
    note: json['note'] as String?,
  );

  final String? note;

  Json toJson() => {
    'note': ?note,
  };

  @override
  List<Object?> get values => [note];
}

final class Transcription extends Model {
  const new({
    required this.text,
    required this.language,
  });

  factory fromJson(Json json) => Transcription(
    text: json['text']! as String,
    language: Language.read(json['language']),
  );

  final String text;
  final Language language;

  Json toJson() => {
    'text': text,
    'language': language.code,
  };

  @override
  List<Object?> get values => [text, language];
}

/// How the promised arrival stands. `slack_min` is the time between the expected arrival and the promise; null when no unit can go. late: below 0
/// or no unit. at_risk: below 10. ok: the rest. Null for jobs whose unit has arrived.
final class Risk extends Model {
  const new({
    required this.level,
    required this.slackMin,
  });

  factory fromJson(Json json) => Risk(
    level: RiskLevel.read(json['level']),
    slackMin: maybe(json['slack_min'], readInt),
  );

  final RiskLevel level;
  final int? slackMin;

  Json toJson() => {
    'level': level.code,
    'slack_min': slackMin,
  };

  @override
  List<Object?> get values => [level, slackMin];
}

final class BookingBrief extends Model implements Listed {
  const new({
    required this.id,
    required this.code,
    required this.state,
    required this.kind,
    required this.service,
    required this.place,
    required this.destination,
    required this.windowStart,
    required this.windowEnd,
    required this.dueAt,
    required this.etaAt,
    required this.unit,
    required this.customerName,
    required this.customerPhone,
    required this.totalFils,
    required this.risk,
    required this.simulated,
    required this.version,
  });

  factory fromJson(Json json) => BookingBrief(
    id: json['id']! as String,
    code: json['code']! as String,
    state: BookingState.read(json['state']),
    kind: BookingKind.read(json['kind']),
    service: ServiceRef.fromJson(json['service']! as Json),
    place: Place.fromJson(json['place']! as Json),
    destination: maybe(json['destination'], (it) => Place.fromJson(it as Json)),
    windowStart: readInstant(json['window_start']),
    windowEnd: readInstant(json['window_end']),
    dueAt: readInstant(json['due_at']),
    etaAt: maybe(json['eta_at'], readInstant),
    unit: maybe(json['unit'], (it) => UnitRef.fromJson(it as Json)),
    customerName: LocalText.fromJson(json['customer_name']! as Json),
    customerPhone: json['customer_phone'] as String?,
    totalFils: readInt(json['total_fils']),
    risk: maybe(json['risk'], (it) => Risk.fromJson(it as Json)),
    simulated: json['simulated']! as bool,
    version: readInt(json['version']),
  );

  final String id;
  final String code;
  final BookingState state;
  final BookingKind kind;
  final ServiceRef service;
  final Place place;
  final Place? destination;
  final DateTime windowStart;
  final DateTime windowEnd;

  /// The arrival that was promised
  final DateTime dueAt;

  /// The arrival that is expected. An estimate
  final DateTime? etaAt;
  final UnitRef? unit;
  final LocalText customerName;

  /// Only for dispatchers and administrators
  final String? customerPhone;
  final int totalFils;

  /// Only for dispatchers and administrators
  final Risk? risk;
  final bool simulated;
  final int version;

  Json toJson() => {
    'id': id,
    'code': code,
    'state': state.code,
    'kind': kind.code,
    'service': service.toJson(),
    'place': place.toJson(),
    'destination': destination?.toJson(),
    'window_start': windowStart.toIso8601String(),
    'window_end': windowEnd.toIso8601String(),
    'due_at': dueAt.toIso8601String(),
    'eta_at': etaAt?.toIso8601String(),
    'unit': unit?.toJson(),
    'customer_name': customerName.toJson(),
    'customer_phone': customerPhone,
    'total_fils': totalFils,
    'risk': risk?.toJson(),
    'simulated': simulated,
    'version': version,
  };

  @override
  List<Object?> get values => [id, code, state, kind, service, place, destination, windowStart, windowEnd, dueAt, etaAt, unit, customerName, customerPhone, totalFils, risk, simulated, version];
}

final class BookingPage extends Model {
  const new({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory fromJson(Json json) => BookingPage(
    items: readList(json['items'], (it) => BookingBrief.fromJson(it as Json)),
    page: readInt(json['page']),
    limit: readInt(json['limit']),
    total: readInt(json['total']),
  );

  final List<BookingBrief> items;
  final int page;
  final int limit;
  final int total;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
    'page': page,
    'limit': limit,
    'total': total,
  };

  @override
  List<Object?> get values => [items, page, limit, total];
}

final class BookingTimes extends Model {
  const new({
    required this.confirmedAt,
    required this.assignedAt,
    required this.acceptedAt,
    required this.departedAt,
    required this.arrivedAt,
    required this.startedAt,
    required this.finishedAt,
    required this.cancelledAt,
  });

  factory fromJson(Json json) => BookingTimes(
    confirmedAt: readInstant(json['confirmed_at']),
    assignedAt: maybe(json['assigned_at'], readInstant),
    acceptedAt: maybe(json['accepted_at'], readInstant),
    departedAt: maybe(json['departed_at'], readInstant),
    arrivedAt: maybe(json['arrived_at'], readInstant),
    startedAt: maybe(json['started_at'], readInstant),
    finishedAt: maybe(json['finished_at'], readInstant),
    cancelledAt: maybe(json['cancelled_at'], readInstant),
  );

  final DateTime confirmedAt;

  /// The first time a unit was assigned
  final DateTime? assignedAt;
  final DateTime? acceptedAt;
  final DateTime? departedAt;
  final DateTime? arrivedAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime? cancelledAt;

  Json toJson() => {
    'confirmed_at': confirmedAt.toIso8601String(),
    'assigned_at': assignedAt?.toIso8601String(),
    'accepted_at': acceptedAt?.toIso8601String(),
    'departed_at': departedAt?.toIso8601String(),
    'arrived_at': arrivedAt?.toIso8601String(),
    'started_at': startedAt?.toIso8601String(),
    'finished_at': finishedAt?.toIso8601String(),
    'cancelled_at': cancelledAt?.toIso8601String(),
  };

  @override
  List<Object?> get values => [confirmedAt, assignedAt, acceptedAt, departedAt, arrivedAt, startedAt, finishedAt, cancelledAt];
}

/// What the person who asked may do with this booking now. The app shows only these buttons
final class BookingRights extends Model {
  const new({
    required this.cancel,
    required this.cancelFeeFils,
    required this.reschedule,
    required this.edit,
    required this.assign,
    required this.unassign,
    required this.speedUp,
    required this.steps,
  });

  factory fromJson(Json json) => BookingRights(
    cancel: json['cancel']! as bool,
    cancelFeeFils: readInt(json['cancel_fee_fils']),
    reschedule: json['reschedule']! as bool,
    edit: json['edit']! as bool,
    assign: json['assign']! as bool,
    unassign: json['unassign']! as bool,
    speedUp: json['speed_up']! as bool,
    steps: readList(json['steps'], JobStep.read),
  );

  final bool cancel;

  /// What cancelling costs the customer now
  final int cancelFeeFils;

  /// By talking to the agent
  final bool reschedule;
  final bool edit;
  final bool assign;

  /// With the step release
  final bool unassign;
  final bool speedUp;
  final List<JobStep> steps;

  Json toJson() => {
    'cancel': cancel,
    'cancel_fee_fils': cancelFeeFils,
    'reschedule': reschedule,
    'edit': edit,
    'assign': assign,
    'unassign': unassign,
    'speed_up': speedUp,
    'steps': [for (final it in steps) it.code],
  };

  @override
  List<Object?> get values => [cancel, cancelFeeFils, reschedule, edit, assign, unassign, speedUp, steps];
}

final class Booking extends Model implements Listed {
  const new({
    required this.id,
    required this.code,
    required this.state,
    required this.kind,
    required this.service,
    required this.place,
    required this.destination,
    required this.addressNote,
    required this.notes,
    required this.customer,
    required this.windowStart,
    required this.windowEnd,
    required this.dueAt,
    required this.durationMin,
    required this.etaAt,
    required this.unit,
    required this.unitPhone,
    required this.answerBy,
    required this.lines,
    required this.totalFils,
    required this.vatFils,
    required this.cancelFeeFils,
    required this.endReason,
    required this.endNote,
    required this.proofNote,
    required this.photos,
    required this.times,
    required this.reschedules,
    required this.conversationId,
    required this.agentAlone,
    required this.spedUp,
    required this.simulated,
    required this.risk,
    required this.can,
    required this.version,
  });

  factory fromJson(Json json) => Booking(
    id: json['id']! as String,
    code: json['code']! as String,
    state: BookingState.read(json['state']),
    kind: BookingKind.read(json['kind']),
    service: ServiceRef.fromJson(json['service']! as Json),
    place: Place.fromJson(json['place']! as Json),
    destination: maybe(json['destination'], (it) => Place.fromJson(it as Json)),
    addressNote: json['address_note'] as String?,
    notes: json['notes'] as String?,
    customer: Person.fromJson(json['customer']! as Json),
    windowStart: readInstant(json['window_start']),
    windowEnd: readInstant(json['window_end']),
    dueAt: readInstant(json['due_at']),
    durationMin: readInt(json['duration_min']),
    etaAt: maybe(json['eta_at'], readInstant),
    unit: maybe(json['unit'], (it) => UnitRef.fromJson(it as Json)),
    unitPhone: json['unit_phone'] as String?,
    answerBy: maybe(json['answer_by'], readInstant),
    lines: readList(json['lines'], (it) => PriceLine.fromJson(it as Json)),
    totalFils: readInt(json['total_fils']),
    vatFils: readInt(json['vat_fils']),
    cancelFeeFils: readInt(json['cancel_fee_fils']),
    endReason: maybe(json['end_reason'], EndReason.read),
    endNote: json['end_note'] as String?,
    proofNote: json['proof_note'] as String?,
    photos: readList(json['photos'], (it) => Photo.fromJson(it as Json)),
    times: BookingTimes.fromJson(json['times']! as Json),
    reschedules: readInt(json['reschedules']),
    conversationId: json['conversation_id'] as String?,
    agentAlone: json['agent_alone']! as bool,
    spedUp: json['sped_up']! as bool,
    simulated: json['simulated']! as bool,
    risk: maybe(json['risk'], (it) => Risk.fromJson(it as Json)),
    can: BookingRights.fromJson(json['can']! as Json),
    version: readInt(json['version']),
  );

  final String id;
  final String code;
  final BookingState state;
  final BookingKind kind;
  final ServiceRef service;
  final Place place;
  final Place? destination;
  final String? addressNote;

  /// What the customer said about the problem
  final String? notes;

  /// The account, with the name and the number that were given for this booking. For technicians the number is null once the job has ended
  final Person customer;
  final DateTime windowStart;
  final DateTime windowEnd;
  final DateTime dueAt;
  final int durationMin;
  final DateTime? etaAt;
  final UnitRef? unit;

  /// From departure until the end
  final String? unitPhone;

  /// Until when the unit can count on having time to answer. From then on the job can go to another unit at any moment (`job_gone`). Null when no
  /// offer is waiting, and always null for customers
  final DateTime? answerBy;
  final List<PriceLine> lines;
  final int totalFils;
  final int vatFils;

  /// The fee that was charged. 0 unless cancelled late
  final int cancelFeeFils;
  final EndReason? endReason;

  /// Not shown to customers (null)
  final String? endNote;
  final String? proofNote;
  final List<Photo> photos;
  final BookingTimes times;
  final int reschedules;

  /// Null for technicians
  final String? conversationId;
  final bool agentAlone;
  final bool spedUp;
  final bool simulated;

  /// Only for dispatchers and administrators
  final Risk? risk;
  final BookingRights can;
  final int version;

  Json toJson() => {
    'id': id,
    'code': code,
    'state': state.code,
    'kind': kind.code,
    'service': service.toJson(),
    'place': place.toJson(),
    'destination': destination?.toJson(),
    'address_note': addressNote,
    'notes': notes,
    'customer': customer.toJson(),
    'window_start': windowStart.toIso8601String(),
    'window_end': windowEnd.toIso8601String(),
    'due_at': dueAt.toIso8601String(),
    'duration_min': durationMin,
    'eta_at': etaAt?.toIso8601String(),
    'unit': unit?.toJson(),
    'unit_phone': unitPhone,
    'answer_by': answerBy?.toIso8601String(),
    'lines': [for (final it in lines) it.toJson()],
    'total_fils': totalFils,
    'vat_fils': vatFils,
    'cancel_fee_fils': cancelFeeFils,
    'end_reason': endReason?.code,
    'end_note': endNote,
    'proof_note': proofNote,
    'photos': [for (final it in photos) it.toJson()],
    'times': times.toJson(),
    'reschedules': reschedules,
    'conversation_id': conversationId,
    'agent_alone': agentAlone,
    'sped_up': spedUp,
    'simulated': simulated,
    'risk': risk?.toJson(),
    'can': can.toJson(),
    'version': version,
  };

  @override
  List<Object?> get values => [id, code, state, kind, service, place, destination, addressNote, notes, customer, windowStart, windowEnd, dueAt, durationMin, etaAt, unit, unitPhone, answerBy, lines, totalFils, vatFils, cancelFeeFils, endReason, endNote, proofNote, photos, times, reschedules, conversationId, agentAlone, spedUp, simulated, risk, can, version];
}

final class BookingEvent extends Model {
  const new({
    required this.id,
    required this.kind,
    required this.at,
    required this.recordedAt,
    required this.actor,
    required this.actorName,
    required this.details,
  });

  factory fromJson(Json json) => BookingEvent(
    id: json['id']! as String,
    kind: BookingEventKind.read(json['kind']),
    at: readInstant(json['at']),
    recordedAt: readInstant(json['recorded_at']),
    actor: BookingEventActor.read(json['actor']),
    actorName: maybe(json['actor_name'], (it) => LocalText.fromJson(it as Json)),
    details: json['details']! as Json,
  );

  final String id;
  final BookingEventKind kind;

  /// When it happened
  final DateTime at;

  /// When the server learned of it
  final DateTime recordedAt;
  final BookingEventActor actor;
  final LocalText? actorName;

  /// The keys of `x-details` at `BookingEventKind`
  final Json details;

  Json toJson() => {
    'id': id,
    'kind': kind.code,
    'at': at.toIso8601String(),
    'recorded_at': recordedAt.toIso8601String(),
    'actor': actor.code,
    'actor_name': actorName?.toJson(),
    'details': details,
  };

  @override
  List<Object?> get values => [id, kind, at, recordedAt, actor, actorName, details];
}

final class BookingDetail extends Model {
  const new({
    required this.booking,
    required this.events,
  });

  factory fromJson(Json json) => BookingDetail(
    booking: Booking.fromJson(json['booking']! as Json),
    events: readList(json['events'], (it) => BookingEvent.fromJson(it as Json)),
  );

  final Booking booking;

  /// The oldest first
  final List<BookingEvent> events;

  Json toJson() => {
    'booking': booking.toJson(),
    'events': [for (final it in events) it.toJson()],
  };

  @override
  List<Object?> get values => [booking, events];
}

final class UpdateBookingRequest extends Model {
  const new({
    this.addressNote,
    this.notes,
  });

  factory fromJson(Json json) => UpdateBookingRequest(
    addressNote: json['address_note'] as String?,
    notes: json['notes'] as String?,
  );

  final String? addressNote;
  final String? notes;

  Json toJson() => {
    'address_note': ?addressNote,
    'notes': ?notes,
  };

  @override
  List<Object?> get values => [addressNote, notes];
}

final class CancelBookingRequest extends Model {
  const new({
    required this.reason,
    this.note,
    required this.feeFils,
  });

  factory fromJson(Json json) => CancelBookingRequest(
    reason: EndReason.read(json['reason']),
    note: json['note'] as String?,
    feeFils: readInt(json['fee_fils']),
  );

  final EndReason reason;
  final String? note;
  final int feeFils;

  Json toJson() => {
    'reason': reason.code,
    'note': ?note,
    'fee_fils': feeFils,
  };

  @override
  List<Object?> get values => [reason, note, feeFils];
}

final class TakeStepRequest extends Model {
  const new({
    required this.step,
    required this.occurredAt,
    this.endReason,
    this.note,
    this.photoIds,
  });

  factory fromJson(Json json) => TakeStepRequest(
    step: JobStep.read(json['step']),
    occurredAt: readInstant(json['occurred_at']),
    endReason: maybe(json['end_reason'], EndReason.read),
    note: json['note'] as String?,
    photoIds: maybe(json['photo_ids'], (it) => readList(it, (it) => it as String)),
  );

  final JobStep step;
  final DateTime occurredAt;
  final EndReason? endReason;

  /// Needed for decline, release and fail; for finish without a photo
  final String? note;
  final List<String>? photoIds;

  Json toJson() => {
    'step': step.code,
    'occurred_at': occurredAt.toIso8601String(),
    'end_reason': ?endReason?.code,
    'note': ?note,
    'photo_ids': ?photoIds,
  };

  @override
  List<Object?> get values => [step, occurredAt, endReason, note, photoIds];
}

final class Track extends Model implements Versioned {
  const new({
    required this.bookingId,
    required this.state,
    required this.unit,
    required this.position,
    required this.legs,
    required this.etaAt,
    required this.etaFrom,
    required this.etaTo,
    required this.spedUp,
    required this.at,
    required this.version,
  });

  factory fromJson(Json json) => Track(
    bookingId: json['booking_id']! as String,
    state: BookingState.read(json['state']),
    unit: maybe(json['unit'], (it) => UnitRef.fromJson(it as Json)),
    position: maybe(json['position'], (it) => UnitPosition.fromJson(it as Json)),
    legs: readList(json['legs'], (it) => Point.fromJson(it as Json)),
    etaAt: maybe(json['eta_at'], readInstant),
    etaFrom: maybe(json['eta_from'], readInstant),
    etaTo: maybe(json['eta_to'], readInstant),
    spedUp: json['sped_up']! as bool,
    at: readInstant(json['at']),
    version: readInt(json['version']),
  );

  final String bookingId;
  final BookingState state;
  final UnitRef? unit;
  final UnitPosition? position;

  /// The way that is left, as a sketch
  final List<Point> legs;
  final DateTime? etaAt;

  /// The estimate as a range
  final DateTime? etaFrom;
  final DateTime? etaTo;
  final bool spedUp;
  final DateTime at;

  /// The version of the booking
  final int version;

  Json toJson() => {
    'booking_id': bookingId,
    'state': state.code,
    'unit': unit?.toJson(),
    'position': position?.toJson(),
    'legs': [for (final it in legs) it.toJson()],
    'eta_at': etaAt?.toIso8601String(),
    'eta_from': etaFrom?.toIso8601String(),
    'eta_to': etaTo?.toIso8601String(),
    'sped_up': spedUp,
    'at': at.toIso8601String(),
    'version': version,
  };

  @override
  List<Object?> get values => [bookingId, state, unit, position, legs, etaAt, etaFrom, etaTo, spedUp, at, version];
}

final class UnitPosition extends Model {
  const new({
    required this.lat,
    required this.lng,
    required this.heading,
  });

  factory fromJson(Json json) => UnitPosition(
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    heading: readInt(json['heading']),
  );

  final double lat;
  final double lng;
  final int heading;

  Json toJson() => {
    'lat': lat,
    'lng': lng,
    'heading': heading,
  };

  @override
  List<Object?> get values => [lat, lng, heading];
}

final class MyDay extends Model {
  const new({
    required this.unit,
    required this.day,
    required this.jobs,
  });

  factory fromJson(Json json) => MyDay(
    unit: Unit.fromJson(json['unit']! as Json),
    day: readDay(json['day']),
    jobs: readList(json['jobs'], (it) => Booking.fromJson(it as Json)),
  );

  final Unit unit;
  final DateTime day;
  final List<Booking> jobs;

  Json toJson() => {
    'unit': unit.toJson(),
    'day': writeDay(day)!,
    'jobs': [for (final it in jobs) it.toJson()],
  };

  @override
  List<Object?> get values => [unit, day, jobs];
}

final class Unit extends Model implements Listed {
  const new({
    required this.id,
    required this.code,
    required this.kind,
    required this.name,
    required this.vehicle,
    required this.plate,
    required this.phone,
    required this.hasAccount,
    required this.skills,
    required this.hubId,
    required this.lat,
    required this.lng,
    required this.heading,
    required this.duty,
    required this.shiftStart,
    required this.shiftEnd,
    required this.offUntil,
    required this.offReason,
    required this.activity,
    required this.bookingId,
    required this.etaAt,
    required this.jobsToday,
    required this.version,
  });

  factory fromJson(Json json) => Unit(
    id: json['id']! as String,
    code: json['code']! as String,
    kind: UnitKind.read(json['kind']),
    name: LocalText.fromJson(json['name']! as Json),
    vehicle: LocalText.fromJson(json['vehicle']! as Json),
    plate: json['plate']! as String,
    phone: json['phone'] as String?,
    hasAccount: json['has_account']! as bool,
    skills: readList(json['skills'], Skill.read),
    hubId: json['hub_id']! as String,
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    heading: readInt(json['heading']),
    duty: UnitDuty.read(json['duty']),
    shiftStart: maybe(json['shift_start'], readInstant),
    shiftEnd: maybe(json['shift_end'], readInstant),
    offUntil: maybe(json['off_until'], readInstant),
    offReason: json['off_reason'] as String?,
    activity: UnitActivity.read(json['activity']),
    bookingId: json['booking_id'] as String?,
    etaAt: maybe(json['eta_at'], readInstant),
    jobsToday: readInt(json['jobs_today']),
    version: readInt(json['version']),
  );

  final String id;
  final String code;
  final UnitKind kind;
  final LocalText name;
  final LocalText vehicle;
  final String plate;
  final String? phone;

  /// Somebody can sign in as its technician
  final bool hasAccount;
  final List<Skill> skills;
  final String hubId;
  final double lat;
  final double lng;
  final int heading;
  final UnitDuty duty;

  /// The shift that runs now or the next one within a day
  final DateTime? shiftStart;
  final DateTime? shiftEnd;
  final DateTime? offUntil;
  final String? offReason;
  final UnitActivity activity;

  /// The job in progress or the next one
  final String? bookingId;
  final DateTime? etaAt;
  final int jobsToday;
  final int version;

  Json toJson() => {
    'id': id,
    'code': code,
    'kind': kind.code,
    'name': name.toJson(),
    'vehicle': vehicle.toJson(),
    'plate': plate,
    'phone': phone,
    'has_account': hasAccount,
    'skills': [for (final it in skills) it.code],
    'hub_id': hubId,
    'lat': lat,
    'lng': lng,
    'heading': heading,
    'duty': duty.code,
    'shift_start': shiftStart?.toIso8601String(),
    'shift_end': shiftEnd?.toIso8601String(),
    'off_until': offUntil?.toIso8601String(),
    'off_reason': offReason,
    'activity': activity.code,
    'booking_id': bookingId,
    'eta_at': etaAt?.toIso8601String(),
    'jobs_today': jobsToday,
    'version': version,
  };

  @override
  List<Object?> get values => [id, code, kind, name, vehicle, plate, phone, hasAccount, skills, hubId, lat, lng, heading, duty, shiftStart, shiftEnd, offUntil, offReason, activity, bookingId, etaAt, jobsToday, version];
}

final class UnitList extends Model {
  const new({
    required this.items,
  });

  factory fromJson(Json json) => UnitList(
    items: readList(json['items'], (it) => Unit.fromJson(it as Json)),
  );

  final List<Unit> items;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
  };

  @override
  List<Object?> get values => [items];
}

final class SetDutyRequest extends Model {
  const new({
    required this.offUntil,
    this.reason,
  });

  factory fromJson(Json json) => SetDutyRequest(
    offUntil: maybe(json['off_until'], readInstant),
    reason: json['reason'] as String?,
  );

  /// At most 14 days ahead. Null brings the unit back
  final DateTime? offUntil;

  /// Needed when it goes off
  final String? reason;

  Json toJson() => {
    'off_until': offUntil?.toIso8601String(),
    'reason': ?reason,
  };

  @override
  List<Object?> get values => [offUntil, reason];
}

final class DutyChange extends Model {
  const new({
    required this.unit,
    required this.moved,
    required this.withoutUnit,
  });

  factory fromJson(Json json) => DutyChange(
    unit: Unit.fromJson(json['unit']! as Json),
    moved: readInt(json['moved']),
    withoutUnit: readList(json['without_unit'], (it) => BookingBrief.fromJson(it as Json)),
  );

  final Unit unit;

  /// Jobs that another unit has now
  final int moved;
  final List<BookingBrief> withoutUnit;

  Json toJson() => {
    'unit': unit.toJson(),
    'moved': moved,
    'without_unit': [for (final it in withoutUnit) it.toJson()],
  };

  @override
  List<Object?> get values => [unit, moved, withoutUnit];
}

final class AssignUnitRequest extends Model {
  const new({
    required this.unitId,
  });

  factory fromJson(Json json) => AssignUnitRequest(
    unitId: json['unit_id']! as String,
  );

  final String unitId;

  Json toJson() => {
    'unit_id': unitId,
  };

  @override
  List<Object?> get values => [unitId];
}

final class Candidate extends Model {
  const new({
    required this.unit,
    required this.fits,
    required this.whyNot,
    required this.travelMin,
    required this.freeAt,
    required this.arrivesAt,
    required this.jobsToday,
    required this.current,
  });

  factory fromJson(Json json) => Candidate(
    unit: UnitRef.fromJson(json['unit']! as Json),
    fits: json['fits']! as bool,
    whyNot: maybe(json['why_not'], CandidateWhyNot.read),
    travelMin: maybe(json['travel_min'], readInt),
    freeAt: maybe(json['free_at'], readInstant),
    arrivesAt: maybe(json['arrives_at'], readInstant),
    jobsToday: readInt(json['jobs_today']),
    current: json['current']! as bool,
  );

  final UnitRef unit;
  final bool fits;
  final CandidateWhyNot? whyNot;
  final int? travelMin;
  final DateTime? freeAt;
  final DateTime? arrivesAt;
  final int jobsToday;

  /// Has the job at the moment
  final bool current;

  Json toJson() => {
    'unit': unit.toJson(),
    'fits': fits,
    'why_not': whyNot?.code,
    'travel_min': travelMin,
    'free_at': freeAt?.toIso8601String(),
    'arrives_at': arrivesAt?.toIso8601String(),
    'jobs_today': jobsToday,
    'current': current,
  };

  @override
  List<Object?> get values => [unit, fits, whyNot, travelMin, freeAt, arrivesAt, jobsToday, current];
}

final class CandidateList extends Model {
  const new({
    required this.items,
  });

  factory fromJson(Json json) => CandidateList(
    items: readList(json['items'], (it) => Candidate.fromJson(it as Json)),
  );

  final List<Candidate> items;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
  };

  @override
  List<Object?> get values => [items];
}

final class Alert extends Model {
  const new({
    required this.id,
    required this.kind,
    required this.at,
    required this.conversationId,
    required this.bookingId,
    required this.text,
  });

  factory fromJson(Json json) => Alert(
    id: json['id']! as String,
    kind: AlertKind.read(json['kind']),
    at: readInstant(json['at']),
    conversationId: json['conversation_id'] as String?,
    bookingId: json['booking_id'] as String?,
    text: LocalText.fromJson(json['text']! as Json),
  );

  /// The kind and what it is about: the same alert has the same id
  final String id;
  final AlertKind kind;
  final DateTime at;
  final String? conversationId;
  final String? bookingId;
  final LocalText text;

  Json toJson() => {
    'id': id,
    'kind': kind.code,
    'at': at.toIso8601String(),
    'conversation_id': conversationId,
    'booking_id': bookingId,
    'text': text.toJson(),
  };

  @override
  List<Object?> get values => [id, kind, at, conversationId, bookingId, text];
}

final class TodayNumbers extends Model {
  const new({
    required this.openJobs,
    required this.atRiskJobs,
    required this.lateJobs,
    required this.doneJobs,
    required this.unitsOnDuty,
    required this.unitsFree,
    required this.conversationsOpen,
    required this.waitingForHuman,
    required this.assignSecondsMedian,
    required this.agentAlonePercent,
  });

  factory fromJson(Json json) => TodayNumbers(
    openJobs: readInt(json['open_jobs']),
    atRiskJobs: readInt(json['at_risk_jobs']),
    lateJobs: readInt(json['late_jobs']),
    doneJobs: readInt(json['done_jobs']),
    unitsOnDuty: readInt(json['units_on_duty']),
    unitsFree: readInt(json['units_free']),
    conversationsOpen: readInt(json['conversations_open']),
    waitingForHuman: readInt(json['waiting_for_human']),
    assignSecondsMedian: maybe(json['assign_seconds_median'], readInt),
    agentAlonePercent: maybe(json['agent_alone_percent'], readDouble),
  );

  final int openJobs;
  final int atRiskJobs;
  final int lateJobs;
  final int doneJobs;
  final int unitsOnDuty;
  final int unitsFree;
  final int conversationsOpen;
  final int waitingForHuman;

  /// Urgent jobs of today: from the yes of the customer until a unit has accepted
  final int? assignSecondsMedian;
  final double? agentAlonePercent;

  Json toJson() => {
    'open_jobs': openJobs,
    'at_risk_jobs': atRiskJobs,
    'late_jobs': lateJobs,
    'done_jobs': doneJobs,
    'units_on_duty': unitsOnDuty,
    'units_free': unitsFree,
    'conversations_open': conversationsOpen,
    'waiting_for_human': waitingForHuman,
    'assign_seconds_median': assignSecondsMedian,
    'agent_alone_percent': agentAlonePercent,
  };

  @override
  List<Object?> get values => [openJobs, atRiskJobs, lateJobs, doneJobs, unitsOnDuty, unitsFree, conversationsOpen, waitingForHuman, assignSecondsMedian, agentAlonePercent];
}

final class Online extends Model {
  const new({
    required this.dispatchers,
    required this.technicians,
    required this.customers,
  });

  factory fromJson(Json json) => Online(
    dispatchers: readInt(json['dispatchers']),
    technicians: readInt(json['technicians']),
    customers: readInt(json['customers']),
  );

  final int dispatchers;
  final int technicians;
  final int customers;

  Json toJson() => {
    'dispatchers': dispatchers,
    'technicians': technicians,
    'customers': customers,
  };

  @override
  List<Object?> get values => [dispatchers, technicians, customers];
}

final class Board extends Model {
  const new({
    required this.at,
    required this.units,
    required this.jobs,
    required this.conversations,
    required this.alerts,
    required this.today,
    required this.online,
  });

  factory fromJson(Json json) => Board(
    at: readInstant(json['at']),
    units: readList(json['units'], (it) => Unit.fromJson(it as Json)),
    jobs: readList(json['jobs'], (it) => BookingBrief.fromJson(it as Json)),
    conversations: readList(json['conversations'], (it) => Conversation.fromJson(it as Json)),
    alerts: readList(json['alerts'], (it) => Alert.fromJson(it as Json)),
    today: TodayNumbers.fromJson(json['today']! as Json),
    online: Online.fromJson(json['online']! as Json),
  );

  final DateTime at;
  final List<Unit> units;
  final List<BookingBrief> jobs;
  final List<Conversation> conversations;
  final List<Alert> alerts;
  final TodayNumbers today;
  final Online online;

  Json toJson() => {
    'at': at.toIso8601String(),
    'units': [for (final it in units) it.toJson()],
    'jobs': [for (final it in jobs) it.toJson()],
    'conversations': [for (final it in conversations) it.toJson()],
    'alerts': [for (final it in alerts) it.toJson()],
    'today': today.toJson(),
    'online': online.toJson(),
  };

  @override
  List<Object?> get values => [at, units, jobs, conversations, alerts, today, online];
}

final class PlanRequest extends Model {
  const new({
    required this.day,
  });

  factory fromJson(Json json) => PlanRequest(
    day: readDay(json['day']),
  );

  /// Today or one of the next 14 days
  final DateTime day;

  Json toJson() => {
    'day': writeDay(day)!,
  };

  @override
  List<Object?> get values => [day];
}

final class ApplyPlanRequest extends Model {
  const new({
    required this.day,
    required this.fingerprint,
  });

  factory fromJson(Json json) => ApplyPlanRequest(
    day: readDay(json['day']),
    fingerprint: json['fingerprint']! as String,
  );

  final DateTime day;
  final String fingerprint;

  Json toJson() => {
    'day': writeDay(day)!,
    'fingerprint': fingerprint,
  };

  @override
  List<Object?> get values => [day, fingerprint];
}

final class PlanChange extends Model {
  const new({
    required this.booking,
    required this.fromUnit,
    required this.toUnit,
    required this.travelBeforeMin,
    required this.travelAfterMin,
  });

  factory fromJson(Json json) => PlanChange(
    booking: BookingBrief.fromJson(json['booking']! as Json),
    fromUnit: maybe(json['from_unit'], (it) => UnitRef.fromJson(it as Json)),
    toUnit: UnitRef.fromJson(json['to_unit']! as Json),
    travelBeforeMin: maybe(json['travel_before_min'], readInt),
    travelAfterMin: readInt(json['travel_after_min']),
  );

  final BookingBrief booking;
  final UnitRef? fromUnit;
  final UnitRef toUnit;
  final int? travelBeforeMin;
  final int travelAfterMin;

  Json toJson() => {
    'booking': booking.toJson(),
    'from_unit': fromUnit?.toJson(),
    'to_unit': toUnit.toJson(),
    'travel_before_min': travelBeforeMin,
    'travel_after_min': travelAfterMin,
  };

  @override
  List<Object?> get values => [booking, fromUnit, toUnit, travelBeforeMin, travelAfterMin];
}

final class Plan extends Model {
  const new({
    required this.day,
    required this.fingerprint,
    required this.applied,
    required this.jobs,
    required this.travelNowMin,
    required this.travelNearestMin,
    required this.travelPlanMin,
    required this.changes,
    required this.withoutUnit,
  });

  factory fromJson(Json json) => Plan(
    day: readDay(json['day']),
    fingerprint: json['fingerprint']! as String,
    applied: json['applied']! as bool,
    jobs: readInt(json['jobs']),
    travelNowMin: maybe(json['travel_now_min'], readInt),
    travelNearestMin: readInt(json['travel_nearest_min']),
    travelPlanMin: readInt(json['travel_plan_min']),
    changes: readList(json['changes'], (it) => PlanChange.fromJson(it as Json)),
    withoutUnit: readList(json['without_unit'], (it) => BookingBrief.fromJson(it as Json)),
  );

  final DateTime day;
  final String fingerprint;
  final bool applied;

  /// Jobs that could be planned freely
  final int jobs;

  /// Driving in the current plan. Null while a job has no unit
  final int? travelNowMin;

  /// Driving when each job, in the order of booking, takes the nearest unit
  final int travelNearestMin;

  /// Driving in this plan
  final int travelPlanMin;
  final List<PlanChange> changes;
  final List<BookingBrief> withoutUnit;

  Json toJson() => {
    'day': writeDay(day)!,
    'fingerprint': fingerprint,
    'applied': applied,
    'jobs': jobs,
    'travel_now_min': travelNowMin,
    'travel_nearest_min': travelNearestMin,
    'travel_plan_min': travelPlanMin,
    'changes': [for (final it in changes) it.toJson()],
    'without_unit': [for (final it in withoutUnit) it.toJson()],
  };

  @override
  List<Object?> get values => [day, fingerprint, applied, jobs, travelNowMin, travelNearestMin, travelPlanMin, changes, withoutUnit];
}

/// What the agent has said so far of the message that it is writing: everything, not only the new piece. The finished message comes as `message`
/// with the same number, and replaces it.
final class Writing extends Model {
  const new({
    required this.seq,
    required this.language,
    required this.text,
  });

  factory fromJson(Json json) => Writing(
    seq: readInt(json['seq']),
    language: Language.read(json['language']),
    text: json['text']! as String,
  );

  final int seq;
  final Language language;
  final String text;

  Json toJson() => {
    'seq': seq,
    'language': language.code,
    'text': text,
  };

  @override
  List<Object?> get values => [seq, language, text];
}

final class BookingLive extends Model {
  const new({
    required this.booking,
    required this.track,
  });

  factory fromJson(Json json) => BookingLive(
    booking: Booking.fromJson(json['booking']! as Json),
    track: Track.fromJson(json['track']! as Json),
  );

  final Booking booking;
  final Track track;

  Json toJson() => {
    'booking': booking.toJson(),
    'track': track.toJson(),
  };

  @override
  List<Object?> get values => [booking, track];
}

final class UnitMove extends Model {
  const new({
    required this.id,
    required this.lat,
    required this.lng,
    required this.heading,
    required this.etaAt,
  });

  factory fromJson(Json json) => UnitMove(
    id: json['id']! as String,
    lat: readDouble(json['lat']),
    lng: readDouble(json['lng']),
    heading: readInt(json['heading']),
    etaAt: maybe(json['eta_at'], readInstant),
  );

  final String id;
  final double lat;
  final double lng;
  final int heading;
  final DateTime? etaAt;

  Json toJson() => {
    'id': id,
    'lat': lat,
    'lng': lng,
    'heading': heading,
    'eta_at': etaAt?.toIso8601String(),
  };

  @override
  List<Object?> get values => [id, lat, lng, heading, etaAt];
}

/// Every unit that has moved since the last event of this kind. What a unit does, and for whom, comes as `unit`
final class UnitMoves extends Model {
  const new({
    required this.at,
    required this.items,
  });

  factory fromJson(Json json) => UnitMoves(
    at: readInstant(json['at']),
    items: readList(json['items'], (it) => UnitMove.fromJson(it as Json)),
  );

  final DateTime at;
  final List<UnitMove> items;

  Json toJson() => {
    'at': at.toIso8601String(),
    'items': [for (final it in items) it.toJson()],
  };

  @override
  List<Object?> get values => [at, items];
}

/// It does not belong to this list any more
final class Gone extends Model {
  const new({
    required this.id,
  });

  factory fromJson(Json json) => Gone(
    id: json['id']! as String,
  );

  final String id;

  Json toJson() => {
    'id': id,
  };

  @override
  List<Object?> get values => [id];
}

final class Period extends Model {
  const new({
    required this.from,
    required this.to,
  });

  factory fromJson(Json json) => Period(
    from: readDay(json['from']),
    to: readDay(json['to']),
  );

  final DateTime from;
  final DateTime to;

  Json toJson() => {
    'from': writeDay(from)!,
    'to': writeDay(to)!,
  };

  @override
  List<Object?> get values => [from, to];
}

final class DayValue extends Model {
  const new({
    required this.day,
    required this.value,
  });

  factory fromJson(Json json) => DayValue(
    day: readDay(json['day']),
    value: maybe(json['value'], readDouble),
  );

  final DateTime day;

  /// Null on a day without cases
  final double? value;

  Json toJson() => {
    'day': writeDay(day)!,
    'value': value,
  };

  @override
  List<Object?> get values => [day, value];
}

final class Figure extends Model {
  const new({
    required this.value,
    required this.previous,
    required this.cases,
    required this.series,
  });

  factory fromJson(Json json) => Figure(
    value: maybe(json['value'], readDouble),
    previous: maybe(json['previous'], readDouble),
    cases: readInt(json['cases']),
    series: readList(json['series'], (it) => DayValue.fromJson(it as Json)),
  );

  /// Null when there is no case
  final double? value;

  /// The same for the period before. Null when there is no case, or when the history does not reach back over all of it
  final double? previous;

  /// On how many cases the value stands
  final int cases;

  /// One entry for each day of the period
  final List<DayValue> series;

  Json toJson() => {
    'value': value,
    'previous': previous,
    'cases': cases,
    'series': [for (final it in series) it.toJson()],
  };

  @override
  List<Object?> get values => [value, previous, cases, series];
}

final class HistogramBin extends Model {
  const new({
    required this.fromMin,
    required this.toMin,
    required this.trips,
  });

  factory fromJson(Json json) => HistogramBin(
    fromMin: maybe(json['from_min'], readInt),
    toMin: maybe(json['to_min'], readInt),
    trips: readInt(json['trips']),
  );

  /// Null for everything below
  final int? fromMin;

  /// Null for everything above
  final int? toMin;
  final int trips;

  Json toJson() => {
    'from_min': fromMin,
    'to_min': toMin,
    'trips': trips,
  };

  @override
  List<Object?> get values => [fromMin, toMin, trips];
}

final class CategoryFigures extends Model {
  const new({
    required this.category,
    required this.bookings,
    required this.done,
    required this.deadlineMetPercent,
  });

  factory fromJson(Json json) => CategoryFigures(
    category: Category.read(json['category']),
    bookings: readInt(json['bookings']),
    done: readInt(json['done']),
    deadlineMetPercent: maybe(json['deadline_met_percent'], readDouble),
  );

  final Category category;
  final int bookings;
  final int done;
  final double? deadlineMetPercent;

  Json toJson() => {
    'category': category.code,
    'bookings': bookings,
    'done': done,
    'deadline_met_percent': deadlineMetPercent,
  };

  @override
  List<Object?> get values => [category, bookings, done, deadlineMetPercent];
}

final class Kpis extends Model {
  const new({
    required this.period,
    required this.previous,
    required this.bookings,
    required this.agentAlonePercent,
    required this.takeovers,
    required this.assignSeconds,
    required this.deadlineMetPercent,
    required this.etaWithin5Percent,
    required this.etaErrorMedian,
    required this.etaErrors,
    required this.categories,
  });

  factory fromJson(Json json) => Kpis(
    period: Period.fromJson(json['period']! as Json),
    previous: Period.fromJson(json['previous']! as Json),
    bookings: Figure.fromJson(json['bookings']! as Json),
    agentAlonePercent: Figure.fromJson(json['agent_alone_percent']! as Json),
    takeovers: Figure.fromJson(json['takeovers']! as Json),
    assignSeconds: Figure.fromJson(json['assign_seconds']! as Json),
    deadlineMetPercent: Figure.fromJson(json['deadline_met_percent']! as Json),
    etaWithin5Percent: Figure.fromJson(json['eta_within_5_percent']! as Json),
    etaErrorMedian: Figure.fromJson(json['eta_error_median']! as Json),
    etaErrors: readList(json['eta_errors'], (it) => HistogramBin.fromJson(it as Json)),
    categories: readList(json['categories'], (it) => CategoryFigures.fromJson(it as Json)),
  );

  final Period period;
  final Period previous;
  final Figure bookings;
  final Figure agentAlonePercent;
  final Figure takeovers;

  /// Urgent jobs: the median time from the yes of the customer until a unit has accepted
  final Figure assignSeconds;
  final Figure deadlineMetPercent;
  final Figure etaWithin5Percent;

  /// The median of arrival minus the estimate at departure, in minutes. Above 0 means later than estimated
  final Figure etaErrorMedian;

  /// Arrival minus the estimate at departure, in steps of 2 minutes from -11 to 11 and one open step at each end. `from_min` belongs to a step,
  /// `to_min` to the next one. Trips that a visitor sped up are left out.
  final List<HistogramBin> etaErrors;
  final List<CategoryFigures> categories;

  Json toJson() => {
    'period': period.toJson(),
    'previous': previous.toJson(),
    'bookings': bookings.toJson(),
    'agent_alone_percent': agentAlonePercent.toJson(),
    'takeovers': takeovers.toJson(),
    'assign_seconds': assignSeconds.toJson(),
    'deadline_met_percent': deadlineMetPercent.toJson(),
    'eta_within_5_percent': etaWithin5Percent.toJson(),
    'eta_error_median': etaErrorMedian.toJson(),
    'eta_errors': [for (final it in etaErrors) it.toJson()],
    'categories': [for (final it in categories) it.toJson()],
  };

  @override
  List<Object?> get values => [period, previous, bookings, agentAlonePercent, takeovers, assignSeconds, deadlineMetPercent, etaWithin5Percent, etaErrorMedian, etaErrors, categories];
}

final class User extends Model implements Listed {
  const new({
    required this.id,
    required this.email,
    required this.role,
    required this.name,
    required this.phone,
    required this.disabled,
    required this.sharedDemo,
    required this.unit,
    required this.lastSeenAt,
    required this.createdAt,
    required this.version,
  });

  factory fromJson(Json json) => User(
    id: json['id']! as String,
    email: json['email']! as String,
    role: Role.read(json['role']),
    name: LocalText.fromJson(json['name']! as Json),
    phone: json['phone'] as String?,
    disabled: json['disabled']! as bool,
    sharedDemo: json['shared_demo']! as bool,
    unit: maybe(json['unit'], (it) => UnitRef.fromJson(it as Json)),
    lastSeenAt: maybe(json['last_seen_at'], readInstant),
    createdAt: readInstant(json['created_at']),
    version: readInt(json['version']),
  );

  final String id;
  final String email;
  final Role role;
  final LocalText name;
  final String? phone;
  final bool disabled;
  final bool sharedDemo;
  final UnitRef? unit;
  final DateTime? lastSeenAt;
  final DateTime createdAt;
  final int version;

  Json toJson() => {
    'id': id,
    'email': email,
    'role': role.code,
    'name': name.toJson(),
    'phone': phone,
    'disabled': disabled,
    'shared_demo': sharedDemo,
    'unit': unit?.toJson(),
    'last_seen_at': lastSeenAt?.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
    'version': version,
  };

  @override
  List<Object?> get values => [id, email, role, name, phone, disabled, sharedDemo, unit, lastSeenAt, createdAt, version];
}

final class UserPage extends Model {
  const new({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory fromJson(Json json) => UserPage(
    items: readList(json['items'], (it) => User.fromJson(it as Json)),
    page: readInt(json['page']),
    limit: readInt(json['limit']),
    total: readInt(json['total']),
  );

  final List<User> items;
  final int page;
  final int limit;
  final int total;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
    'page': page,
    'limit': limit,
    'total': total,
  };

  @override
  List<Object?> get values => [items, page, limit, total];
}

final class CreateUserRequest extends Model {
  const new({
    required this.email,
    required this.name,
    this.nameAr,
    this.phone,
    required this.role,
    required this.password,
    this.unitId,
  });

  factory fromJson(Json json) => CreateUserRequest(
    email: json['email']! as String,
    name: json['name']! as String,
    nameAr: json['name_ar'] as String?,
    phone: json['phone'] as String?,
    role: Role.read(json['role']),
    password: json['password']! as String,
    unitId: json['unit_id'] as String?,
  );

  final String email;
  final String name;
  final String? nameAr;
  final String? phone;
  final Role role;
  final String password;

  /// For a technician: the unit without an account that they drive
  final String? unitId;

  Json toJson() => {
    'email': email,
    'name': name,
    'name_ar': ?nameAr,
    'phone': ?phone,
    'role': role.code,
    'password': password,
    'unit_id': ?unitId,
  };

  @override
  List<Object?> get values => [email, name, nameAr, phone, role, password, unitId];
}

final class UpdateUserRequest extends Model implements Versioned {
  const new({
    required this.version,
    this.role,
    this.disabled,
  });

  factory fromJson(Json json) => UpdateUserRequest(
    version: readInt(json['version']),
    role: maybe(json['role'], Role.read),
    disabled: json['disabled'] as bool?,
  );

  final int version;
  final Role? role;
  final bool? disabled;

  Json toJson() => {
    'version': version,
    'role': ?role?.code,
    'disabled': ?disabled,
  };

  @override
  List<Object?> get values => [version, role, disabled];
}

final class ActivityEntry extends Model {
  const new({
    required this.id,
    required this.at,
    required this.actor,
    required this.action,
    required this.subject,
    required this.details,
  });

  factory fromJson(Json json) => ActivityEntry(
    id: json['id']! as String,
    at: readInstant(json['at']),
    actor: maybe(json['actor'], (it) => Person.fromJson(it as Json)),
    action: ActivityAction.read(json['action']),
    subject: LocalText.fromJson(json['subject']! as Json),
    details: json['details']! as Json,
  );

  final String id;
  final DateTime at;

  /// Null when the account does not exist any more
  final Person? actor;
  final ActivityAction action;

  /// What it was done to. The name of the person, the service or the customer in both languages; the code of the booking (also when it got a unit)
  /// or of the unit; for `plan_applied` the day as `2026-12-24`. Codes and days are the same in both
  final LocalText subject;

  /// The keys of `x-details` at `ActivityAction`
  final Json details;

  Json toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'actor': actor?.toJson(),
    'action': action.code,
    'subject': subject.toJson(),
    'details': details,
  };

  @override
  List<Object?> get values => [id, at, actor, action, subject, details];
}

final class ActivityPage extends Model {
  const new({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory fromJson(Json json) => ActivityPage(
    items: readList(json['items'], (it) => ActivityEntry.fromJson(it as Json)),
    page: readInt(json['page']),
    limit: readInt(json['limit']),
    total: readInt(json['total']),
  );

  final List<ActivityEntry> items;
  final int page;
  final int limit;
  final int total;

  Json toJson() => {
    'items': [for (final it in items) it.toJson()],
    'page': page,
    'limit': limit,
    'total': total,
  };

  @override
  List<Object?> get values => [items, page, limit, total];
}

final class Received extends Model {
  const new({
    required this.stored,
    required this.skipped,
  });

  factory fromJson(Json json) => Received(
    stored: readInt(json['stored']),
    skipped: readInt(json['skipped']),
  );

  final int stored;
  final int skipped;

  Json toJson() => {
    'stored': stored,
    'skipped': skipped,
  };

  @override
  List<Object?> get values => [stored, skipped];
}

final class SimulateWhatsappRequest extends Model {
  const new({
    required this.phone,
    required this.name,
    required this.type,
    this.text,
    this.location,
  });

  factory fromJson(Json json) => SimulateWhatsappRequest(
    phone: json['phone']! as String,
    name: json['name']! as String,
    type: SimulateWhatsappRequestType.read(json['type']),
    text: json['text'] as String?,
    location: maybe(json['location'], (it) => PinRequest.fromJson(it as Json)),
  );

  final String phone;
  final String name;
  final SimulateWhatsappRequestType type;

  /// The words, or the id of the button
  final String? text;
  final PinRequest? location;

  Json toJson() => {
    'phone': phone,
    'name': name,
    'type': type.code,
    'text': ?text,
    'location': ?location?.toJson(),
  };

  @override
  List<Object?> get values => [phone, name, type, text, location];
}

final class SimulatedWhatsapp extends Model {
  const new({
    required this.conversationId,
    required this.incoming,
    required this.outgoing,
  });

  factory fromJson(Json json) => SimulatedWhatsapp(
    conversationId: json['conversation_id']! as String,
    incoming: json['incoming']! as Json,
    outgoing: readList(json['outgoing'], (it) => it as Json),
  );

  final String conversationId;

  /// The webhook that was built and signed
  final Json incoming;

  /// The requests that would go to the Cloud API
  final List<Json> outgoing;

  Json toJson() => {
    'conversation_id': conversationId,
    'incoming': incoming,
    'outgoing': outgoing,
  };

  @override
  List<Object?> get values => [conversationId, incoming, outgoing];
}
