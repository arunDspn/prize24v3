import 'dart:async';

import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:flutter/foundation.dart';

/// What one refresh attempt produced, and what the caller must do about it.
@immutable
sealed class const RefreshOutcome();

/// A fresh token pair was issued and persisted.
@immutable
final class const RefreshSucceeded() extends RefreshOutcome;

/// The refresh did not produce a session.
@immutable
final class const RefreshFailed({
  /// The error that caused the failure, if the attempt threw.
  ///
  /// `null` when the repository simply reported "could not refresh" — for
  /// example when there is no stored refresh token to present.
  final Object? error,

  /// Whether this failure ends the local session.
  ///
  /// Defaults to `true`: fail closed, because a session we cannot renew is
  /// a session we cannot vouch for.
  ///
  /// A project whose datasource distinguishes *connectivity* failures from
  /// *session* failures should construct this with `signsOut: false` for
  /// the connectivity case — a dropped connection says nothing about the
  /// session, and destroying a valid one over a network blip is the worse
  /// failure. The default backends here surface both as a plain `false`
  /// from [LoginRepository.refreshToken], so they cannot yet tell the two
  /// apart; making that distinction requires typed failures from the
  /// datasource layer.
  final bool signsOut = true,
}) extends RefreshOutcome;

/// Performs the token refresh **at most once at a time** and classifies the
/// result.
///
/// The single-flight matters because a burst of parallel requests all
/// answering `401` is the *normal* case when an access token lapses, not an
/// exotic race: some minutes after sign-in, every in-flight request fails at
/// once. Firing one refresh per 401 would rotate the refresh token
/// repeatedly and hand the server a token it has already rotated away —
/// which a rotating-refresh backend reads as token reuse, and answers by
/// revoking the whole session family. Collapsing them into one attempt is a
/// correctness requirement, not an optimization.
///
/// The repository is supplied as a **provider** rather than an instance:
/// resolving it eagerly at registration time would close a DI cycle
/// (repository -> HTTP client -> auth interceptor -> `AuthSDK` -> this).
/// Deferring the lookup breaks the cycle without needing a late-binding
/// setter — and, unlike a setter, it is guaranteed to be available the first
/// time a 401 arrives, including before any screen has mounted.
class SessionRefresher(final LoginRepository Function() _repository) {
  /// Zone marker for async work started by [refresh].
  ///
  /// See [isReentrantCall].
  static const _inRefreshZoneKey = #authSessionRefreshInFlight;

  Future<RefreshOutcome>? _inFlight;

  /// Whether an attempt is currently running.
  bool get isRefreshing => _inFlight != null;

  /// Whether the caller is running *inside* an in-flight refresh request.
  ///
  /// Guards against a deadlock that is otherwise structurally reachable the
  /// moment a network interceptor is wired to `handleAuthenticationFailed`:
  /// the refresh endpoint answering `401` on its own failure modes (an
  /// expired or rejected refresh token — exactly when it is most likely)
  /// makes the interceptor call back into the auth failure path, which joins
  /// the single flight it is already inside, and waits for itself forever.
  ///
  /// Detecting it by zone rather than by endpoint keeps the knowledge local:
  /// no marker has to be threaded through the transport layer, and no caller
  /// has to remember to set one.
  static bool get isReentrantCall => Zone.current[_inRefreshZoneKey] == true;

  /// Refreshes the session, joining an in-flight attempt if there is one.
  ///
  /// Every concurrent caller observes the same [RefreshOutcome].
  Future<RefreshOutcome> refresh() {
    final existing = _inFlight;
    if (existing != null) return existing;

    // The attempt runs synchronously up to its first `await`, so this
    // assignment always happens before any other caller can observe
    // `_inFlight` — there is no window in which two attempts start.
    final attempt = _attempt();
    _inFlight = attempt;

    return attempt.whenComplete(() {
      // Only clear if this attempt is still the current one. Single-flight
      // collapses *concurrent* attempts; it must never memoize one refresh
      // forever, or a genuinely stale token could never recover.
      if (identical(_inFlight, attempt)) _inFlight = null;
    });
  }

  Future<RefreshOutcome> _attempt() => runZoned(() async {
    try {
      final refreshed = await _repository().refreshToken();
      return refreshed ? const RefreshSucceeded() : const RefreshFailed();
    } on Object catch (error) {
      return RefreshFailed(error: error);
    }
  }, zoneValues: const {_inRefreshZoneKey: true});
}
