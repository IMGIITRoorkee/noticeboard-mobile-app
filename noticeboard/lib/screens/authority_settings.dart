import 'package:flutter/material.dart';

import '../bloc/authority_settings_bloc.dart';
import '../global/global_constants.dart';
import '../global/global_functions.dart';
import '../models/authority.dart';
import '../styles/app_colors.dart';
import '../styles/authority_settings_consts.dart';

/// Lets the person choose whose notices they get notifications for.
class AuthoritySettings extends StatefulWidget {
  final AuthoritySettingsBloc? bloc;
  const AuthoritySettings({Key? key, this.bloc}) : super(key: key);

  @override
  State<AuthoritySettings> createState() => _AuthoritySettingsState();
}

class _AuthoritySettingsState extends State<AuthoritySettings>
    with WidgetsBindingObserver {
  late final AuthoritySettingsBloc _bloc =
      widget.bloc ?? AuthoritySettingsBloc(onSaveFailed: showSaveFailed);
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _expanded = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bloc.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bloc.disposeStreams();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _bloc.refreshPermission();
  }

  static void showSaveFailed() {
    snackKey.currentState?.showSnackBar(const SnackBar(
      content: Text('Could not save your change. Please try again.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: context.colors.background,
        leadingWidth: 40.0,
        leading: IconButton(
          icon: screenPopIcon(context.colors.text),
          onPressed: () => navigatorKey.currentState!.pop(),
        ),
        title: authoritySettingsHeading,
      ),
      body: StreamBuilder<AuthoritySettingsState>(
        stream: _bloc.stateStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return buildLoadFailed();
          if (!snapshot.hasData) return Center(child: spinner());
          return buildSettings(snapshot.data!);
        },
      ),
    );
  }

  Widget buildSettings(AuthoritySettingsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.blocked) buildBlockedNotice(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 19.0, vertical: 8.0),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: searchAuthoritiesDecoration(context),
          ),
        ),
        Expanded(child: buildList(state)),
      ],
    );
  }

  Widget buildList(AuthoritySettingsState state) {
    final String query = _searchController.text.trim().toLowerCase();
    final List<Widget> rows = [];

    for (final Authority group in state.groups) {
      if (query.isEmpty) {
        rows.add(buildGroup(state, group));
        if (group.children.isNotEmpty && _expanded.contains(group.slug)) {
          rows.addAll(group.leaves.map((leaf) => buildAuthority(state, leaf)));
        }
        continue;
      }

      final Iterable<Authority> matches = group.leaves
          .where((leaf) => leaf.name.toLowerCase().contains(query));
      if (matches.isEmpty) continue;
      // No switch here: it would also flip the authorities that are hidden
      if (group.children.isNotEmpty) {
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(19.0, 16.0, 19.0, 4.0),
          child: Text(group.name, style: groupCountTxtStyle(context)),
        ));
      }
      rows.addAll(matches.map((leaf) => buildAuthority(state, leaf)));
    }

    if (rows.isEmpty) {
      return Center(
          child: Text('No authority matches your search',
              style: groupCountTxtStyle(context)));
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) => rows[index],
    );
  }

  Widget buildGroup(AuthoritySettingsState state, Authority group) {
    if (group.children.isEmpty) return buildAuthority(state, group);

    final bool expanded = _expanded.contains(group.slug);
    return ListTile(
      key: ValueKey(group.slug),
      onTap: () => setState(() => expanded
          ? _expanded.remove(group.slug)
          : _expanded.add(group.slug)),
      leading: Icon(expanded ? Icons.expand_less : Icons.expand_more),
      minLeadingWidth: 0,
      title: Text(group.name, style: groupTxtStyle(context)),
      subtitle: Text('${state.countOn(group)} of ${group.leaves.length} on',
          style: groupCountTxtStyle(context)),
      trailing: Switch(
        value: state.isOn(group),
        activeThumbColor: globalBlueColor,
        onChanged: (on) => _bloc.toggle(group, on),
      ),
    );
  }

  Widget buildAuthority(AuthoritySettingsState state, Authority authority) {
    return SwitchListTile(
      key: ValueKey(authority.slug),
      contentPadding: const EdgeInsets.only(left: 56.0, right: 16.0),
      dense: true,
      title: Text(authority.name, style: authorityTxtStyle),
      value: state.isOn(authority),
      activeThumbColor: globalBlueColor,
      onChanged: (on) => _bloc.toggle(authority, on),
    );
  }

  Widget buildBlockedNotice() {
    return Container(
      color: context.colors.tint,
      padding: const EdgeInsets.fromLTRB(19.0, 8.0, 8.0, 8.0),
      child: Row(
        children: [
          const Expanded(
            child: Text('Notifications are blocked on this phone, so you will '
                'not get any.'),
          ),
          TextButton(onPressed: _bloc.unblock, child: const Text('Turn on')),
        ],
      ),
    );
  }

  Widget buildLoadFailed() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Could not load your notification settings'),
          TextButton(onPressed: _bloc.load, child: const Text('Try again')),
        ],
      ),
    );
  }
}
