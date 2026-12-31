import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';

import '../models/authority.dart';
import '../repository/authority_settings_repository.dart';
import '../services/notifications/push_permission.dart';

class AuthoritySettingsState {
  final List<Authority> groups;

  /// Slugs of the authorities that are switched on.
  final Set<String> subscribed;

  /// This phone shows no notifications, whatever the switches say.
  final bool blocked;

  AuthoritySettingsState(this.groups, this.subscribed, this.blocked);

  bool isOn(Authority authority) =>
      authority.leaves.every((leaf) => subscribed.contains(leaf.slug));

  int countOn(Authority group) =>
      group.leaves.where((leaf) => subscribed.contains(leaf.slug)).length;
}

class AuthoritySettingsBloc {
  AuthoritySettingsBloc({
    AuthoritySettingsRepository? repository,
    PushPermission? permission,
    required this.onSaveFailed,
  })  : _repository = repository ?? AuthoritySettingsRepository(),
        _permission = permission ?? PushPermission();

  final AuthoritySettingsRepository _repository;
  final PushPermission _permission;
  final VoidCallback onSaveFailed;

  // Outlives the screen: loading before the last save has landed would show
  // the old switches, and the next change would then undo that save
  static Future<void>? _runningSave;

  final _stateController = StreamController<AuthoritySettingsState>();
  Stream<AuthoritySettingsState> get stateStream => _stateController.stream;

  Authority? _root;
  Set<String> _subscribed = {};
  Set<String> _saved = {};
  bool _saving = false;
  bool _allowed = true;
  bool _asked = false;

  Future<void> load() async {
    if (_runningSave != null) await _runningSave;
    try {
      await _fetch();
      _allowed = await _permission.isAllowed();
      _emit();
    } catch (e) {
      log('Authority settings: could not load: $e');
      if (!_stateController.isClosed) _stateController.addError(e);
    }
  }

  /// Switches an authority, or every authority of a group.
  Future<void> toggle(Authority authority, bool on) async {
    if (on && !await _ensureAllowed()) return;

    final Set<String> slugs = authority.leaves.map((leaf) => leaf.slug).toSet();
    _subscribed =
        on ? _subscribed.union(slugs) : _subscribed.difference(slugs);
    _emit();
    if (_saving) return;
    final Future<void> save = _runningSave = _save();
    await save;
    if (_runningSave == save) _runningSave = null;
  }

  /// The permission can change in system settings while the app is open.
  Future<void> refreshPermission() async {
    _allowed = await _permission.isAllowed();
    _emit();
  }

  /// Asks for the permission, or opens system settings if that was refused.
  Future<void> unblock() async {
    if (_asked) {
      await _permission.openSystemSettings();
    } else {
      await _ensureAllowed();
    }
  }

  Future<bool> _ensureAllowed() async {
    _allowed = await _permission.isAllowed();
    if (!_allowed) {
      _allowed = await _permission.request();
      _asked = true;
    }
    _emit();
    return _allowed;
  }

  // One request at a time. Switches flipped meanwhile go out in the next one.
  Future<void> _save() async {
    _saving = true;
    try {
      while (!setEquals(_subscribed, _saved)) {
        final Set<String> wanted = _subscribed;
        await _repository.save(_root!, wanted);
        _saved = wanted;
      }
      return;
    } catch (e) {
      log('Authority settings: could not save: $e');
      _subscribed = _saved;
      _emit();
      onSaveFailed();
    } finally {
      _saving = false;
    }
    // The server may have saved some of it, or all of it but too late
    try {
      await _fetch();
      _emit();
    } catch (_) {}
  }

  Future<void> _fetch() async {
    final Set<String> shown = _subscribed;
    final Authority root = await _repository.fetchTree();
    // Switched meanwhile, so this reply is older than what is on the screen
    if (!identical(_subscribed, shown)) return;
    _root = root;
    _saved = root.leaves
        .where((leaf) => leaf.subscribed)
        .map((leaf) => leaf.slug)
        .toSet();
    _subscribed = _saved;
  }

  void _emit() {
    if (_stateController.isClosed || _root == null) return;
    _stateController.add(AuthoritySettingsState(_root!.children, _subscribed,
        !_allowed && (_asked || _subscribed.isNotEmpty)));
  }

  void disposeStreams() {
    _stateController.close();
  }
}
