import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/logo_picker.dart';
import '../../data/models.dart';
import '../../data/team_list.dart';
import '../../theme/theme.dart';
import '../../viewmodels/tournament_viewmodel.dart';
import '../../widgets/ui_kit.dart';
import 'match_entry_screen.dart';
import 'result_table_screen.dart';

/// A tournament's home: its matches on top, its teams below.
class TeamManagementScreen extends StatelessWidget {
  const TeamManagementScreen({super.key});

  static void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TournamentViewModel>();
    final tournament = viewModel.activeTournament;
    if (tournament == null) {
      return const Scaffold(
        body: Center(child: Text('No tournament is open.')),
      );
    }
    final next = tournament.nextMatch;

    return Scaffold(
      appBar: AppBar(title: Text(tournament.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _MatchStrip(
                  tournament: tournament,
                  onOpen: (match) =>
                      _open(context, MatchEntryScreen(initialMatch: match)),
                ),
              ),
              if (tournament.hasGroups)
                ..._buildGroups(context, viewModel, tournament)
              else
                ..._buildTeams(context, viewModel, tournament),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActions(
        child: Row(
          children: [
            Expanded(
              child: next == null
                  ? FilledButton(
                      onPressed: () => _open(context, const ResultTableScreen()),
                      child: const Text('Share results'),
                    )
                  : OutlinedButton(
                      onPressed: () => _open(context, const ResultTableScreen()),
                      child: const Text('Results'),
                    ),
            ),
            if (next != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      _open(context, MatchEntryScreen(initialMatch: next)),
                  child: Text('Enter match $next'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _heading(String title, String hint, VoidCallback onPaste) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.section),
                  const SizedBox(height: 2),
                  Text(hint, style: AppText.small),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: onPaste,
              icon: const Icon(Icons.content_paste, size: 18),
              label: const Text('Paste list'),
            ),
          ],
        ),
      );

  // --- One lobby ---

  List<Widget> _buildTeams(
    BuildContext context,
    TournamentViewModel viewModel,
    Tournament tournament,
  ) {
    return [
      SliverToBoxAdapter(
        child: _heading(
          '${tournament.teams.length} teams',
          'Tap a name to rename, or a badge to add a logo.',
          () => _pasteTeams(context, viewModel, tournament.teams.length),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverReorderableList(
          itemCount: tournament.teams.length,
          onReorderItem: viewModel.reorderTeams,
          proxyDecorator: _liftedRow,
          itemBuilder: (context, index) {
            final team = tournament.teams[index];
            return Padding(
              key: ValueKey(team.id),
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                cut: 10,
                padding: const EdgeInsets.fromLTRB(10, 4, 0, 4),
                child: _TeamRow(
                  team: team,
                  onRename: () =>
                      _renameTeams(context, viewModel, tournament.teams, index),
                  onLogo: () => _editLogo(context, viewModel, team),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const SizedBox.square(
                      dimension: 48,
                      child: Icon(Icons.drag_handle, color: AppColors.muted),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ];
  }

  static Widget _liftedRow(Widget child, int index, Animation<double> _) =>
      Material(type: MaterialType.transparency, child: child);

  // --- Groups ---

  List<Widget> _buildGroups(
    BuildContext context,
    TournamentViewModel viewModel,
    Tournament tournament,
  ) {
    final groups = tournament.groupNames ?? [];
    final unassigned = tournament.teams.where((t) => t.group == null).toList();

    return [
      SliverToBoxAdapter(
        child: _heading(
          '${tournament.teams.length} teams in ${groups.length} ${groups.length == 1 ? 'group' : 'groups'}',
          'Hold a team and drag it to another group.',
          () => _pasteTeams(context, viewModel, tournament.teams.length),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _addGroup(context, viewModel, groups),
                  icon: const Icon(Icons.add, size: 20),
                  label: const Text('Add group'),
                ),
              ),
              if (groups.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _fillGroups(context, viewModel),
                    child: const Text('Fill groups'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      if (unassigned.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          sliver: SliverToBoxAdapter(
            child: Panel(
              borderColor: AppColors.danger,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${unassigned.length} without a group',
                    style: AppText.section,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final team in unassigned)
                        _DraggableTeam(
                          team: team,
                          child: SelectTile(
                            selected: false,
                            onTap: () =>
                                _moveTeam(context, viewModel, tournament, team),
                            child: Text(team.name),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverReorderableList(
          itemCount: groups.length,
          onReorderItem: viewModel.reorderGroups,
          proxyDecorator: _liftedRow,
          itemBuilder: (context, index) => Padding(
            key: ValueKey(groups[index]),
            padding: const EdgeInsets.only(bottom: 12),
            child:
                _buildGroup(context, viewModel, tournament, groups[index], index),
          ),
        ),
      ),
    ];
  }

  Widget _buildGroup(
    BuildContext context,
    TournamentViewModel viewModel,
    Tournament tournament,
    String group,
    int index,
  ) {
    final teams = tournament.teams.where((t) => t.group == group).toList();
    return DragTarget<Team>(
      onWillAcceptWithDetails: (details) => details.data.group != group,
      onAcceptWithDetails: (details) =>
          viewModel.updateTeamGroup(details.data.id, group),
      builder: (context, candidates, _) => Panel(
        padding: const EdgeInsets.fromLTRB(4, 4, 0, 8),
        color: candidates.isEmpty ? AppColors.surface : AppColors.raised,
        borderColor: candidates.isEmpty ? AppColors.line : AppColors.accent,
        child: Column(
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const SizedBox.square(
                    dimension: 44,
                    child: Icon(Icons.drag_handle, color: AppColors.muted),
                  ),
                ),
                Expanded(
                  child: Text(
                    group,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.section,
                  ),
                ),
                Text(
                  '${teams.length} ${teams.length == 1 ? 'team' : 'teams'}',
                  style: AppText.small,
                ),
                PopupMenuButton<VoidCallback>(
                  icon: const Icon(Icons.more_vert, color: AppColors.muted),
                  tooltip: 'Options for $group',
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: () => _renameGroup(
                        context,
                        viewModel,
                        tournament.groupNames ?? [],
                        group,
                      ),
                      child: const Text('Rename'),
                    ),
                    PopupMenuItem(
                      value: () => _deleteGroup(context, viewModel, group),
                      child: Text(
                        'Delete',
                        style: AppText.body.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (teams.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Text(
                  'Empty. Drag teams here to add them.',
                  style: AppText.small,
                ),
              ),
            for (final (i, team) in teams.indexed)
              _DraggableTeam(
                team: team,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _TeamRow(
                    team: team,
                    onRename: () => _renameTeams(context, viewModel, teams, i),
                    onLogo: () => _editLogo(context, viewModel, team),
                    trailing: IconButton(
                      icon: const Icon(Icons.swap_vert),
                      color: AppColors.muted,
                      tooltip: 'Move ${team.name} to another group',
                      onPressed: () =>
                          _moveTeam(context, viewModel, tournament, team),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // --- Actions ---

  Future<void> _editLogo(
    BuildContext context,
    TournamentViewModel viewModel,
    Team team,
  ) async {
    if (team.logoPath != null) {
      final remove = await showAppSheet<bool>(
        context,
        title: 'Logo for ${team.name}',
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Choose another'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove logo'),
            ),
          ],
        ),
      );
      if (remove == null) return;
      if (remove) {
        viewModel.updateTeamLogo(team.id, null);
        return;
      }
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await pickLogo();
      if (path != null) viewModel.updateTeamLogo(team.id, path);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That picture couldn\'t be opened. Try another.'),
        ),
      );
    }
  }

  Future<void> _pasteTeams(
    BuildContext context,
    TournamentViewModel viewModel,
    int current,
  ) async {
    final names = await showAppSheet<List<String>>(
      context,
      title: 'Paste your team list',
      builder: (_) => _PasteTeams(current: current),
    );
    if (names != null) viewModel.applyTeamNames(names);
  }

  void _renameTeams(
    BuildContext context,
    TournamentViewModel viewModel,
    List<Team> teams,
    int index,
  ) {
    showAppSheet<void>(
      context,
      title: 'Team name',
      builder: (_) => _RenameTeams(
        teams: List.of(teams),
        start: index,
        onRename: viewModel.updateTeamName,
      ),
    );
  }

  Future<void> _moveTeam(
    BuildContext context,
    TournamentViewModel viewModel,
    Tournament tournament,
    Team team,
  ) async {
    // An empty string takes the team out of its group.
    final picked = await showAppSheet<String>(
      context,
      title: 'Move ${team.name}',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final group in tournament.groupNames ?? <String>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SelectTile(
                selected: team.group == group,
                onTap: () => Navigator.pop(context, group),
                child: Text(group),
              ),
            ),
          if (team.group != null)
            TextButton(
              onPressed: () => Navigator.pop(context, ''),
              child: const Text('Remove from group'),
            ),
        ],
      ),
    );
    if (picked != null) {
      viewModel.updateTeamGroup(team.id, picked.isEmpty ? null : picked);
    }
  }

  Future<void> _addGroup(
    BuildContext context,
    TournamentViewModel viewModel,
    List<String> existing,
  ) async {
    final name = await askForText(
      context,
      title: 'New group',
      label: 'Group name',
      action: 'Add group',
      taken: existing,
    );
    if (name != null) viewModel.addGroup(name);
  }

  Future<void> _renameGroup(
    BuildContext context,
    TournamentViewModel viewModel,
    List<String> existing,
    String group,
  ) async {
    final name = await askForText(
      context,
      title: 'Rename group',
      label: 'Group name',
      action: 'Save',
      initial: group,
      taken: existing.where((g) => g != group).toList(),
    );
    if (name != null && name != group) viewModel.renameGroup(group, name);
  }

  Future<void> _deleteGroup(
    BuildContext context,
    TournamentViewModel viewModel,
    String group,
  ) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete $group?',
      message:
          'Its teams stay in the tournament without a group. Match pairings are drawn again from the remaining groups.',
      action: 'Delete',
    );
    if (confirmed) viewModel.deleteGroup(group);
  }

  Future<void> _fillGroups(
    BuildContext context,
    TournamentViewModel viewModel,
  ) async {
    final text = await askForText(
      context,
      title: 'Fill groups in order',
      label: 'Teams per group',
      action: 'Fill groups',
      initial: '16',
      number: true,
    );
    final count = int.tryParse(text ?? '');
    if (count != null && count > 0) {
      viewModel.distributeTeamsAutomatically(count);
    }
  }
}

class _MatchStrip extends StatelessWidget {
  final Tournament tournament;
  final ValueChanged<int> onOpen;
  const _MatchStrip({required this.tournament, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.read<TournamentViewModel>();
    final next = tournament.nextMatch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Text(
            '${tournament.playedCount} of ${tournament.numberOfMatches} matches played',
            style: AppText.section,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final match in tournament.matchNumbers)
                  Padding(
                    padding: EdgeInsets.only(
                      right: match == tournament.numberOfMatches ? 0 : 8,
                    ),
                    child: StartInView(
                      enabled: match == next,
                      child: _tile(viewModel, match, isNext: match == next),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tile(TournamentViewModel viewModel, int match, {required bool isNext}) {
    final played = tournament.isPlayed(match);
    final top = played
        ? viewModel.leaderboardFor(tournament, matchNumber: match).first
        : null;
    final groups =
        tournament.hasGroups ? tournament.matchAt(match)?.playingGroups : null;
    return SizedBox(
      width: 124,
      child: Panel(
        cut: 10,
        onTap: () => onOpen(match),
        padding: const EdgeInsets.all(12),
        color: isNext ? AppColors.raised : AppColors.surface,
        borderColor: isNext ? AppColors.accent : AppColors.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Match $match', style: AppText.name),
            if (groups != null)
              Text(
                groups
                    .map((g) => g.replaceFirst(RegExp(r'^Group\s+'), ''))
                    .join(' vs '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.small,
              ),
            const SizedBox(height: 8),
            if (top != null)
              Row(
                children: [
                  TeamBadge.of(top.team, size: 24),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      top.team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(color: AppColors.text),
                    ),
                  ),
                ],
              )
            else
              SizedBox(
                height: 24,
                child: Text(
                  isNext ? 'Up next' : 'Not played',
                  style: AppText.small.copyWith(
                    color: isNext ? AppColors.accent : AppColors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  final Team team;
  final VoidCallback onRename;
  final VoidCallback onLogo;
  final Widget trailing;

  const _TeamRow({
    required this.team,
    required this.onRename,
    required this.onLogo,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Semantics(
          button: true,
          label: team.logoPath == null
              ? 'Add a logo for ${team.name}'
              : 'Change the logo for ${team.name}',
          excludeSemantics: true,
          child: InkWell(
            onTap: onLogo,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  TeamBadge.of(team),
                  if (team.logoPath == null)
                    const Positioned(
                      right: -3,
                      bottom: -3,
                      child: CircleAvatar(
                        radius: 9,
                        backgroundColor: AppColors.text,
                        child: Icon(
                          Icons.add_a_photo,
                          size: 10,
                          color: AppColors.background,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: onRename,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
              child: Text(
                team.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.name,
              ),
            ),
          ),
        ),
        trailing,
      ],
    );
  }
}

/// Hold to drag, so a normal swipe still scrolls the list.
class _DraggableTeam extends StatelessWidget {
  final Team team;
  final Widget child;
  const _DraggableTeam({required this.team, required this.child});

  @override
  Widget build(BuildContext context) {
    return LongPressDraggable<Team>(
      data: team,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: FractionalTranslation(
        translation: const Offset(-0.5, -1.2),
        child: SelectTile(selected: true, onTap: null, child: Text(team.name)),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: child),
      child: child,
    );
  }
}

/// Renames one team, or walks through the whole list without closing.
class _RenameTeams extends StatefulWidget {
  final List<Team> teams;
  final int start;
  final void Function(String id, String name) onRename;

  const _RenameTeams({
    required this.teams,
    required this.start,
    required this.onRename,
  });

  @override
  State<_RenameTeams> createState() => _RenameTeamsState();
}

class _RenameTeamsState extends State<_RenameTeams> {
  late int _index = widget.start;
  final _name = TextEditingController();
  final _focus = FocusNode();

  bool get _isLast => _index == widget.teams.length - 1;

  @override
  void initState() {
    super.initState();
    _show(_index);
  }

  @override
  void dispose() {
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _show(int index) {
    _index = index;
    _name.text = widget.teams[index].name;
    _name.selection =
        TextSelection(baseOffset: 0, extentOffset: _name.text.length);
  }

  void _commit() {
    final team = widget.teams[_index];
    final name = _name.text.trim();
    if (name.isNotEmpty && name != team.name) widget.onRename(team.id, name);
  }

  void _next() {
    _commit();
    if (_isLast) {
      Navigator.pop(context);
      return;
    }
    setState(() => _show(_index + 1));
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          focusNode: _focus,
          autofocus: true,
          style: AppText.body.copyWith(fontSize: 17),
          textCapitalization: TextCapitalization.words,
          textInputAction:
              _isLast ? TextInputAction.done : TextInputAction.next,
          onEditingComplete: _next,
          decoration: InputDecoration(
            labelText: 'Team ${_index + 1} of ${widget.teams.length}',
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _commit();
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ),
            if (!_isLast) ...[
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _next,
                  child: const Text('Save and next'),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PasteTeams extends StatefulWidget {
  final int current;
  const _PasteTeams({required this.current});

  @override
  State<_PasteTeams> createState() => _PasteTeamsState();
}

class _PasteTeamsState extends State<_PasteTeams> {
  static const _limit = 1024;
  final _text = TextEditingController();
  List<String> _names = [];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _read() =>
      setState(() => _names = parseTeamNames(_text.text).take(_limit).toList());

  Future<void> _paste() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || clip?.text == null) return;
    _text.text = clip!.text!;
    _read();
  }

  @override
  Widget build(BuildContext context) {
    final found = _names.length;
    final extra = found - widget.current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _paste,
          icon: const Icon(Icons.content_paste, size: 20),
          label: const Text('Paste from clipboard'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _text,
          onChanged: (_) => _read(),
          minLines: 5,
          maxLines: 8,
          style: AppText.body,
          decoration: const InputDecoration(
            hintText: '1. Night Owls\n2. Crimson Hawks\n3. Team Vortex',
          ),
        ),
        const SizedBox(height: 10),
        Text(
          found == 0
              ? 'One team per line. Slot numbers are removed for you.'
              : [
                  _names.take(3).join(', '),
                  if (found > 3) ' and ${found - 3} more',
                  '.',
                  if (extra > 0) ' Adds $extra ${extra == 1 ? 'team' : 'teams'}.',
                  if (extra < 0) ' The last ${-extra} keep their names.',
                ].join(),
          style: AppText.small,
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: found == 0 ? null : () => Navigator.pop(context, _names),
          child: Text(
            found == 0 ? 'Use names' : 'Use $found ${found == 1 ? 'name' : 'names'}',
          ),
        ),
      ],
    );
  }
}
