// Written by tool/api/generate.dart out of the contract, tool/api/openapi.yaml. Changes belong there.
// dart format off
// ignore_for_file: type=lint

import 'package:nida_app/api/model.dart';
import 'package:nida_app/api/models.g.dart';

/// Every schema that has an example, read and written again.
final Map<String, Json Function(Json json)> roundTrip = {
  'Problem': (json) => Problem.fromJson(json).toJson(),
  'Service': (json) => Service.fromJson(json).toJson(),
  'Me': (json) => Me.fromJson(json).toJson(),
  'SignedIn': (json) => SignedIn.fromJson(json).toJson(),
  'Conversation': (json) => Conversation.fromJson(json).toJson(),
  'ConversationPage': (json) => ConversationPage.fromJson(json).toJson(),
  'ConversationDetail': (json) => ConversationDetail.fromJson(json).toJson(),
  'MessageList': (json) => MessageList.fromJson(json).toJson(),
  'Photo': (json) => Photo.fromJson(json).toJson(),
  'Quote': (json) => Quote.fromJson(json).toJson(),
  'Finding': (json) => Finding.fromJson(json).toJson(),
  'Emergency': (json) => Emergency.fromJson(json).toJson(),
  'Message': (json) => Message.fromJson(json).toJson(),
  'ToolCall': (json) => ToolCall.fromJson(json).toJson(),
  'BookingBrief': (json) => BookingBrief.fromJson(json).toJson(),
  'BookingPage': (json) => BookingPage.fromJson(json).toJson(),
  'Booking': (json) => Booking.fromJson(json).toJson(),
  'BookingDetail': (json) => BookingDetail.fromJson(json).toJson(),
  'Track': (json) => Track.fromJson(json).toJson(),
  'MyDay': (json) => MyDay.fromJson(json).toJson(),
  'Unit': (json) => Unit.fromJson(json).toJson(),
  'UnitList': (json) => UnitList.fromJson(json).toJson(),
  'DutyChange': (json) => DutyChange.fromJson(json).toJson(),
  'CandidateList': (json) => CandidateList.fromJson(json).toJson(),
  'Board': (json) => Board.fromJson(json).toJson(),
  'Plan': (json) => Plan.fromJson(json).toJson(),
  'Writing': (json) => Writing.fromJson(json).toJson(),
  'UnitMoves': (json) => UnitMoves.fromJson(json).toJson(),
  'Kpis': (json) => Kpis.fromJson(json).toJson(),
  'User': (json) => User.fromJson(json).toJson(),
  'UserPage': (json) => UserPage.fromJson(json).toJson(),
  'ActivityPage': (json) => ActivityPage.fromJson(json).toJson(),
  'Received': (json) => Received.fromJson(json).toJson(),
  'SimulatedWhatsapp': (json) => SimulatedWhatsapp.fromJson(json).toJson(),
};
