import 'package:material_ui/material_ui.dart';
import 'package:nida_app/api/model.dart';
import 'package:nida_app/api/models.g.dart';
import 'package:nida_app/api/problem.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/l10n/words.dart';

/// What went wrong, in the words of the page. The server sends codes; here each of them has its sentence.
extension FailureWords on BuildContext {
  String explain(Failure failure) => switch (failure) {
    NoAnswer() => words.problemNoAnswer,
    final Refused refused => _refused(refused),
  };

  // No default: a new code of the contract does not compile until it has words.
  String _refused(Refused refused) => switch (refused.code) {
    ProblemCode.notSignedIn || ProblemCode.sessionEnded => words.problemSignedOut,
    ProblemCode.wrongCredentials => words.problemWrongCredentials,
    ProblemCode.notAllowed => words.problemNotAllowed,
    ProblemCode.demoAccountReadOnly => words.problemDemoReadOnly,
    ProblemCode.demoOff => words.problemDemoOff,
    ProblemCode.notFound => words.problemNotFound,
    ProblemCode.conflict => words.problemConflict,
    ProblemCode.wrongState => words.problemWrongState(stateOf(BookingState.read(refused.detail<String>('state')))),
    ProblemCode.emailTaken => words.problemEmailTaken,
    ProblemCode.lastAdmin => words.problemLastAdmin,
    ProblemCode.tooManyOpen => words.problemTooManyOpen(format.number(_int(refused, 'max') ?? 5)),
    ProblemCode.tooManyPhotos => words.photoLimit(format.number(_int(refused, 'max') ?? 8)),
    ProblemCode.conversationClosed => words.problemConversationClosed,
    ProblemCode.conversationFull => words.problemConversationFull,
    ProblemCode.takenByOther => words.problemTakenByOther(_name(refused, 'by')),
    ProblemCode.feeChanged => words.problemFeeChanged(format.moneyInSentence(_int(refused, 'fee_fils') ?? 0)),
    ProblemCode.unitNotFit => words.problemUnitNotFit(switch (refused.detail<String>('why')) {
      'skill' => words.problemUnitNoSkill,
      'off_duty' => words.whyOffDuty,
      _ => words.problemUnitInactive,
    }),
    ProblemCode.unitBusy => words.problemUnitBusy(refused.detail<String>('booking_code') ?? ''),
    ProblemCode.wouldBreakBooking => words.problemWouldBreak(refused.detail<String>('booking_code') ?? ''),
    ProblemCode.planOutdated => words.problemPlanOutdated,
    ProblemCode.alreadySpedUp => words.problemSpedUp,
    ProblemCode.tooLarge => words.problemTooLarge(_size(_int(refused, 'max_bytes') ?? 2000000)),
    ProblemCode.wrongMedia => words.problemWrongMedia,
    ProblemCode.photoUnreadable => words.problemPhotoUnreadable,
    ProblemCode.invalid => words.problemInvalid,
    ProblemCode.tooManyRequests => words.problemTooManyRequests(
      format.wait(refused.retryAfter ?? const Duration(seconds: 30)),
    ),
    ProblemCode.speechOff || ProblemCode.speechFailed => words.problemSpeech,
    ProblemCode.demoBuilding => words.demoBuilding,
    ProblemCode.busy || ProblemCode.databaseDown => words.problemBusy,
    // The agent turns these into words before anybody sees them.
    ProblemCode.outsideArea => words.toolOutsideArea,
    ProblemCode.serviceOff => words.toolServiceOff,
    ProblemCode.noUnit => words.toolNoUnit,
    ProblemCode.slotTaken => words.toolSlotTaken,
    ProblemCode.quoteExpired => words.toolQuoteExpired,
    ProblemCode.quoteSuperseded => words.toolQuoteSuperseded,
    ProblemCode.quoteNotShown => words.toolQuoteNotShown,
    ProblemCode.rescheduleLimit => words.toolRescheduleLimit,
    ProblemCode.safetyHold => words.toolSafetyHold,
    ProblemCode.badRequest ||
    ProblemCode.badSignature ||
    ProblemCode.internal ||
    ProblemCode.other => words.problemServer,
  };

  /// What is wrong with one field of a form. [limit] is the length that the contract asks for, [example] how it should look.
  String explainField(FieldProblem problem, {int? limit, String? example}) => switch (problem.code) {
    FieldProblemCode.missing => words.fieldMissing,
    FieldProblemCode.tooShort =>
      limit == null || limit <= 1 ? words.fieldMissing : words.fieldTooShort(format.number(limit)),
    FieldProblemCode.tooLong when limit != null => words.fieldTooLong(format.number(limit)),
    FieldProblemCode.taken => words.fieldTaken,
    FieldProblemCode.wrongFormat when example != null => words.fieldPhoneFormat(example),
    FieldProblemCode.wrongFormat when problem.path == '/email' => words.fieldEmailFormat,
    _ => words.fieldWrong,
  };

  /// The state of a visit as a customer reads it.
  String stateOf(BookingState state) => switch (state) {
    BookingState.confirmed || BookingState.assigned || BookingState.accepted => words.stateBooked,
    BookingState.enRoute => words.stateOnTheWay,
    BookingState.arrived => words.stateHere,
    BookingState.working => words.stateAtWork,
    BookingState.done => words.stateDone,
    BookingState.notDone => words.stateNotDone,
    BookingState.cancelled || BookingState.other => words.stateCancelled,
  };

  String _name(Refused refused, String key) {
    final name = refused.detail<Json>(key);
    return name == null ? words.appName : '${name[isArabic ? 'ar' : 'en'] ?? words.appName}';
  }

  int? _int(Refused refused, String key) => refused.detail<num>(key)?.toInt();

  /// Two signs that nobody sees keep "2 MB" together on an Arabic page.
  String _size(int bytes) => '\u2066${format.number(bytes / 1000000, decimals: 1)} MB\u2069';
}
