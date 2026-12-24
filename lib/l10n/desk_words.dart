import 'package:flutter/widgets.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/design/icons.dart';
import 'package:nida_app/design/theme.dart';
import 'package:nida_app/design/widgets/dial.dart';
import 'package:nida_app/design/widgets/voice.dart';
import 'package:nida_app/l10n/names.dart';
import 'package:nida_app/l10n/words.dart';
import 'package:nida_app/map/markers.dart';

/// Words of somebody. Their `locale` is null when they are in the language of the page.
typedef Said = ({String text, Locale? locale});

TextDirection? directionOf(Locale? locale) => switch (locale?.languageCode) {
  null => null,
  'ar' => TextDirection.rtl,
  _ => TextDirection.ltr,
};

/// The codes of the contract in the words of the staff. A value that this version of the app does not know gets the most neutral word that there is.
extension DeskWords on BuildContext {
  /// What stands between the parts of a list.
  String get comma => isArabic ? '، ' : ', ';

  /// The state of a job as the staff reads it.
  String jobState(BookingState state) => switch (state) {
    BookingState.confirmed => words.stateConfirmed,
    BookingState.assigned => words.stateAssigned,
    BookingState.accepted => words.stateAccepted,
    BookingState.enRoute => words.stateOnTheWay,
    BookingState.arrived => words.stateArrived,
    BookingState.working => words.stateWorking,
    BookingState.done => words.stateDone,
    BookingState.notDone => words.stateNotDone,
    BookingState.cancelled => words.stateCancelled,
    BookingState.other => words.somethingElse,
  };

  String needOf(HumanReason? reason) => switch (reason) {
    HumanReason.emergency => words.needEmergency,
    HumanReason.asked => words.needAsked,
    HumanReason.notUnderstood => words.needNotUnderstood,
    HumanReason.agentFailed => words.needAgentFailed,
    HumanReason.noUnit => words.needNoUnit,
    HumanReason.needsDecision || HumanReason.other || null => words.needDecision,
  };

  String dangerOf(EmergencyKind? kind) => switch (kind) {
    EmergencyKind.fire => words.dangerFire,
    EmergencyKind.gas => words.dangerGas,
    EmergencyKind.medical => words.dangerMedical,
    EmergencyKind.crime => words.dangerCrime,
    EmergencyKind.other || null => words.needEmergency,
  };

  String activityOf(UnitActivity activity) => switch (activity) {
    UnitActivity.free => words.unitFree,
    UnitActivity.offered => words.unitOffered,
    UnitActivity.driving => words.unitDriving,
    UnitActivity.atCustomer => words.unitAtCustomer,
    UnitActivity.off || UnitActivity.other => words.unitOff,
  };

  String categoryOf(Category category) => switch (category) {
    Category.ac => words.categoryAc,
    Category.plumbing => words.categoryPlumbing,
    Category.electrical => words.categoryElectrical,
    Category.handyman => words.categoryHandyman,
    Category.roadside => words.categoryRoadside,
    Category.other => words.somethingElse,
  };

  String skillOf(Skill skill) => switch (skill) {
    Skill.ac => words.categoryAc,
    Skill.plumbing => words.categoryPlumbing,
    Skill.electrical => words.categoryElectrical,
    Skill.handyman => words.categoryHandyman,
    Skill.tow => words.skillTow,
    Skill.battery => words.skillBattery,
    Skill.tyre => words.skillTyre,
    Skill.fuel => words.skillFuel,
    Skill.lockout => words.skillLockout,
    Skill.other => words.somethingElse,
  };

  String unitKindOf(UnitKind kind) => switch (kind) {
    UnitKind.technician || UnitKind.other => words.kindTechnician,
    UnitKind.towTruck => words.kindTowTruck,
    UnitKind.roadVan => words.kindRoadVan,
  };

  String reasonOf(EndReason reason) => switch (reason) {
    EndReason.customerChangedMind => words.reasonChangedMind,
    EndReason.customerFoundOther => words.reasonFoundOther,
    EndReason.customerAbsent => words.reasonAbsent,
    EndReason.noAccess => words.reasonNoAccess,
    EndReason.needsParts => words.reasonParts,
    EndReason.unsafe => words.reasonUnsafe,
    EndReason.noCapacity => words.reasonNoCapacity,
    EndReason.duplicate => words.reasonDuplicate,
    EndReason.stale => words.reasonStale,
    EndReason.other => words.reasonOther,
  };

  String outcomeOf(ConversationOutcome outcome) => switch (outcome) {
    ConversationOutcome.booked => words.outcomeBooked,
    ConversationOutcome.rescheduled => words.outcomeRescheduled,
    ConversationOutcome.cancelled => words.outcomeCancelled,
    ConversationOutcome.answered => words.outcomeAnswered,
    ConversationOutcome.emergency => words.outcomeEmergency,
    ConversationOutcome.abandoned => words.outcomeAbandoned,
    ConversationOutcome.other => words.somethingElse,
  };

  String roleOf(Role role) => switch (role) {
    Role.customer || Role.other => words.roleCustomer,
    Role.technician => words.roleTechnician,
    Role.dispatcher => words.roleDispatcher,
    Role.admin => words.roleAdmin,
  };

  /// Why a tool said no, in the few words of its line.
  String toolProblem(String? code) => switch (ProblemCode.read(code)) {
    ProblemCode.outsideArea => words.toolOutsideArea,
    ProblemCode.serviceOff => words.toolServiceOff,
    ProblemCode.noUnit => words.toolNoUnit,
    ProblemCode.slotTaken => words.toolSlotTaken,
    ProblemCode.quoteExpired => words.toolQuoteExpired,
    ProblemCode.quoteSuperseded => words.toolQuoteSuperseded,
    ProblemCode.quoteNotShown => words.toolQuoteNotShown,
    ProblemCode.rescheduleLimit => words.toolRescheduleLimit,
    ProblemCode.safetyHold => words.toolSafetyHold,
    ProblemCode.notFound => words.toolNotFound,
    ProblemCode.wrongState => words.toolWrongState,
    ProblemCode.feeChanged => words.toolFeeChanged,
    _ => words.toolFailed,
  };

  /// The words of a message in the language of the page, where the server has them; otherwise as they were said, with the language that they are in.
  Said saying({required String text, required String? altText, required Language language}) => language == this.language
      ? (text: text, locale: null)
      : altText == null
      ? (text: text, locale: Locale(language.code))
      : (text: altText, locale: null);
}

/// The pictures of the codes.
NIconData iconOfDanger(EmergencyKind? kind) => switch (kind) {
  EmergencyKind.fire => NIcons.fire,
  EmergencyKind.gas => NIcons.gas,
  EmergencyKind.medical => NIcons.medical,
  EmergencyKind.crime => NIcons.shield,
  EmergencyKind.other || null => NIcons.warning,
};

NIconData iconOfCategory(Category category) => switch (category) {
  Category.ac => NIcons.ac,
  Category.plumbing => NIcons.plumbing,
  Category.electrical => NIcons.electrical,
  Category.handyman => NIcons.handyman,
  Category.roadside => NIcons.tow,
  Category.other => NIcons.wrench,
};

/// Help on the road has a picture for each service.
NIconData iconOfService(ServiceRef service) => switch (service.code) {
  'battery_jump' || 'battery_change' => NIcons.battery,
  'flat_tyre' => NIcons.tyre,
  'fuel_delivery' => NIcons.fuel,
  'car_lockout' || 'door_lock' => NIcons.lockout,
  _ => iconOfCategory(service.category),
};

NIconData iconOfUnit(UnitKind kind) => switch (kind) {
  UnitKind.towTruck => NIcons.truck,
  UnitKind.roadVan => NIcons.van,
  UnitKind.technician || UnitKind.other => NIcons.wrench,
};

/// How things of the contract look on the map and in the gauges.
extension UnitPicture on Unit {
  UnitLook get look => switch (activity) {
    UnitActivity.free => UnitLook.free,
    UnitActivity.offered => UnitLook.offered,
    UnitActivity.driving => UnitLook.driving,
    UnitActivity.atCustomer => UnitLook.atCustomer,
    UnitActivity.off || UnitActivity.other => UnitLook.off,
  };

  UnitSign get sign => switch (kind) {
    UnitKind.towTruck => UnitSign.tow,
    UnitKind.roadVan => UnitSign.van,
    UnitKind.technician || UnitKind.other => UnitSign.tools,
  };
}

PromiseLook lookOfRisk(Risk? risk) => switch (risk?.level) {
  RiskLevel.late => PromiseLook.late,
  RiskLevel.atRisk => PromiseLook.risk,
  RiskLevel.ok || RiskLevel.other || null => PromiseLook.ok,
};

extension PromisePicture on BookingBrief {
  PromiseLook get promise => lookOfRisk(risk);

  /// The unit has reached the customer.
  bool get there => state == BookingState.arrived || state == BookingState.working;
}

extension PrintPicture on Conversation {
  List<VoiceStroke> get strokes => [
    for (final stroke in voiceprint)
      if (stroke.by != Author.system) (by: speakerOf(stroke.by), size: stroke.size),
  ];
}

Speaker speakerOf(Author author) => switch (author) {
  Author.customer => Speaker.customer,
  Author.dispatcher => Speaker.person,
  Author.agent || Author.system || Author.other => Speaker.nida,
};

extension PlaceWords on BuildContext {
  /// The landmark where there is one, otherwise the community.
  String placeOf(Place place) => local(place.label ?? place.area);
}
