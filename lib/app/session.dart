import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nida_app/api/api.dart';
import 'package:nida_app/app/paths.dart';
import 'package:nida_app/app/store.dart';

/// Where the day of somebody begins.
extension RoleHome on Role {
  String get home => switch (this) {
    Role.customer => Paths.talk,
    Role.technician => Paths.jobs,
    Role.dispatcher || Role.admin => Paths.desk,
    // A role that this version of the app does not know has nothing but its settings.
    Role.other => Paths.settings,
  };

  bool get isStaff => this == Role.dispatcher || this == Role.admin;
}

/// What is known about the person who uses the app.
@immutable
sealed class Access {
  const new();
}

/// The server has been asked who this is and has not answered yet.
final class Asking extends Access {
  const new();
}

/// The server could not be asked. Pages that need a person say so and ask again.
final class Unknown extends Access {
  const new(this.failure);

  final Failure failure;
}

/// Nobody is signed in. [ended]: somebody was, and the server has ended it.
final class Outside extends Access {
  const new({this.ended = false});

  final bool ended;
}

final class Inside extends Access {
  const new(this.me);

  final Me me;

  @override
  bool operator ==(Object other) => other is Inside && other.me == me;

  @override
  int get hashCode => me.hashCode;
}

final accessProvider = NotifierProvider<AccessState, Access>(AccessState.new);

/// Who is signed in; null while nobody is and while it is not known yet.
final sessionProvider = Provider<Me?>(
  (ref) => switch (ref.watch(accessProvider)) {
    Inside(:final me) => me,
    _ => null,
  },
);

/// Signs people in and out. The tokens stay in `lib/api`: here is only who somebody is.
class AccessState extends Notifier<Access> {
  /// Counts what the person has done, so that an older answer never undoes it.
  int _turn = 0;

  Store get _store => ref.read(storeProvider);
  Tokens get _tokens => ref.read(tokensProvider);
  Api get _api => ref.read(apiProvider);

  @override
  Access build() {
    final client = ref.watch(apiClientProvider)
      ?..onRenewed = ((session) => _is(session.user))
      ..onEnded = end;
    ref.onDispose(
      () => client
        ?..onRenewed = null
        ..onEnded = null,
    );
    // A visitor who was never signed in here has nothing to renew. Without a storage nobody knows, so the server is asked.
    if (_store.remembers && _store.read(Kept.signedIn) == null) return const Outside();
    unawaited(Future.microtask(_ask));
    return const Asking();
  }

  /// One renewal tells who is signed in.
  Future<void> _ask() async {
    final turn = _turn;
    try {
      final session = await ref.read(renewProvider)();
      if (turn == _turn && state is Asking) _is(session.user);
    } on Refused catch (refused) {
      if (turn != _turn || state is! Asking) return;
      if (refused.problem.status == 401) {
        _store.write(Kept.signedIn, null);
        state = const Outside();
      } else {
        state = Unknown(refused);
      }
    } on NoAnswer catch (failure) {
      if (turn == _turn && state is Asking) state = Unknown(failure);
    }
  }

  Future<void> askAgain() {
    state = const Asking();
    return _ask();
  }

  /// One click into the demo.
  Future<void> enter(Role role, {required Language language}) async {
    final body = DemoSignInRequest(role: role, language: language, client: _tokens.client);
    await _enter(await _api.demoSignIn(body: body));
  }

  Future<void> signIn({required String email, required String password}) async {
    final body = LoginRequest(email: email, password: password, client: _tokens.client);
    await _enter(await _api.login(body: body));
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required Language language,
  }) async {
    final body = RegisterRequest(
      name: name,
      email: email,
      phone: phone,
      password: password,
      language: language,
      client: _tokens.client,
    );
    await _enter(await _api.register(body: body));
  }

  Future<void> _enter(SignedIn session) async {
    _turn++;
    await _tokens.keep(session);
    _is(session.user);
  }

  /// Ends the session. Without an answer of the server nobody is signed out: its cookie would still be there, and the next visitor of this computer inside.
  Future<void> leave() async {
    _turn++;
    try {
      await _api.logout();
    } on Refused catch (refused) {
      if (refused.problem.status != 401) rethrow;
    }
    await _forget(const Outside());
  }

  /// The server has ended the session: it is too old, the account was switched off, or somebody else has used its key.
  void end() {
    if (state is! Inside) return;
    _turn++;
    unawaited(_forget(const Outside(ended: true)));
  }

  /// The own account has changed.
  void changed(Me me) {
    if (state case Inside(me: final old) when old.id == me.id && me.version >= old.version) _is(me);
  }

  /// Somebody has read that their session has ended.
  void understood() {
    if (state case Outside(ended: true)) state = const Outside();
  }

  void _is(Me me) {
    _store.write(Kept.signedIn, 'yes');
    state = Inside(me);
  }

  Future<void> _forget(Outside outside) async {
    _store.write(Kept.signedIn, null);
    state = outside;
    await _tokens.forget();
  }
}
