import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/ad_service.dart';
import '../../data/brand.dart';
import '../../data/game_info.dart';
import '../../data/models.dart';
import '../../data/pro_service.dart';
import '../../theme/theme.dart';
import '../../viewmodels/tournament_viewmodel.dart';
import '../../widgets/ui_kit.dart';
import '../brand_screen.dart';
import '../pro_screen.dart';
import '../templates/board_data.dart';
import '../templates/board_parts.dart';
import '../templates/board_template.dart';
import 'team_management_screen.dart';

class ResultTableScreen extends StatefulWidget {
  /// Match to show first. Overall standings when null.
  final int? initialMatch;
  const ResultTableScreen({super.key, this.initialMatch});

  @override
  State<ResultTableScreen> createState() => _ResultTableScreenState();
}

class _ResultTableScreenState extends State<ResultTableScreen> {
  static const _thumbWidth = 84.0;
  static const _thumbHeight = 112.0;

  final _boardKey = GlobalKey();
  final _shareKey = GlobalKey();
  late BoardTemplate _template;
  late final ScrollController _templateScroll;
  late int? _match = widget.initialMatch; // null shows overall standings
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _template = BoardTemplate.byId(
      context.read<TournamentViewModel>().lastTemplateId,
    );
    if (!_template.isFree && !context.read<ProService>().isPro) {
      _template = BoardTemplate.all.first;
    }
    final index = BoardTemplate.all.indexOf(_template);
    _templateScroll = ScrollController(
      initialScrollOffset: index < 3 ? 0 : (index - 1) * (_thumbWidth + 10),
    );
    // Sharing ends in an interstitial, so this is the moment to load one.
    AdService.preloadInterstitial();
  }

  @override
  void dispose() {
    _templateScroll.dispose();
    super.dispose();
  }

  void _selectTemplate(BoardTemplate template) {
    setState(() => _template = template);
    context.read<TournamentViewModel>().rememberTemplate(template.id);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TournamentViewModel>();
    final tournament = viewModel.activeTournament;
    if (tournament == null) {
      return const Scaffold(
        body: Center(child: Text('No tournament is open.')),
      );
    }

    final overall = viewModel.leaderboardFor(tournament);
    final data = BoardData.from(
      tournament,
      _match == null
          ? overall
          : viewModel.leaderboardFor(tournament, matchNumber: _match),
      matchNumber: _match,
      qualified: _match == null
          ? viewModel.qualifiedTeamIds(tournament, overall)
          : const {},
    );

    final isPro = context.watch<ProService>().isPro;
    final locked = !_template.isFree && !isPro;

    void openPro() => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProScreen(preview: data, wanted: _template),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results'),
        actions: [
          TextButton.icon(
            onPressed: isPro
                ? () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BrandScreen()),
                  )
                : openPro,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
            label: const Text('Your brand'),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildScopePicker(tournament),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey((_match, _template.id)),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: boardWidth),
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _boardKey,
                      child: Stack(
                        children: [
                          _template.build(
                            data,
                            brand: isPro ? viewModel.brand : const Brand(),
                          ),
                          if (locked)
                            const Positioned.fill(child: _PreviewMark()),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _buildTemplatePicker(data, isPro),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomActions(
            safeArea: false,
            child: Row(
              children: [
                if (tournament.hasGroups && _match == null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _startNextRound(viewModel, tournament, overall),
                      child: const Text('Next round'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: locked
                      ? FilledButton.icon(
                          onPressed: openPro,
                          icon: const Icon(Icons.lock_open, size: 20),
                          label: const Text('Unlock with Pro'),
                        )
                      : FilledButton.icon(
                          key: _shareKey,
                          onPressed: _sharing ? null : () => _share(tournament),
                          icon: _sharing
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.ios_share, size: 20),
                          label: Text(
                            _sharing ? 'Preparing image' : 'Share table',
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SafeArea(top: false, child: BannerAdSlot()),
        ],
      ),
    );
  }

  Widget _buildScopePicker(Tournament tournament) {
    final played = tournament.matchNumbers.where(tournament.isPlayed);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
      child: Row(
        children: [
          for (final match in [null, ...played])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SelectTile(
                selected: _match == match,
                onTap: () => setState(() => _match = match),
                child: Text(match == null ? 'Overall' : 'Match $match'),
              ),
            ),
          if (played.isEmpty)
            const Text('Enter a match to fill the table', style: AppText.small),
        ],
      ),
    );
  }

  Widget _buildTemplatePicker(BoardData data, bool isPro) {
    final preview = data.preview(12);
    return Container(
      height: _thumbHeight + 46,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: ListView.separated(
        controller: _templateScroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        itemCount: BoardTemplate.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final template = BoardTemplate.all[i];
          final selected = template.id == _template.id;
          final locked = !template.isFree && !isPro;
          return Semantics(
            button: true,
            selected: selected,
            label: '${template.name} template${locked ? ', needs Pro' : ''}',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => _selectTemplate(template),
              child: Column(
                children: [
                  Container(
                    width: _thumbWidth,
                    height: _thumbHeight,
                    foregroundDecoration: BoxDecoration(
                      border: Border.all(
                        color: selected ? AppColors.accent : AppColors.line,
                        width: selected ? 3 : 1,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRect(
                          child: RepaintBoundary(
                            child: FittedBox(
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              child: template.build(preview),
                            ),
                          ),
                        ),
                        if (locked)
                          const Positioned(
                            right: 5,
                            bottom: 5,
                            child: CircleAvatar(
                              radius: 11,
                              backgroundColor: AppColors.accent,
                              child: Icon(
                                Icons.lock,
                                size: 13,
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    template.name,
                    style: AppText.small.copyWith(
                      fontSize: 12,
                      color: selected ? AppColors.accent : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- Share ---

  Future<void> _share(Tournament tournament) async {
    setState(() => _sharing = true);
    try {
      final file = await _renderImage(tournament);
      if (!mounted) return;
      AdService.showInterstitial(() => _openShareSheet(tournament, file));
    } catch (_) {
      _shareFailed();
    }
  }

  Future<File> _renderImage(Tournament tournament) async {
    final board =
        _boardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // The board keeps its own size inside the FittedBox, so this exports at
    // 1620 px wide on any phone. Very long tables use less, because phones
    // can't draw images taller than about 8000 px.
    final ratio = (7800 / board.size.height).clamp(0.5, 3.0);
    final image = await board.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final bytes = data!.buffer.asUint8List();
    final directory = await getTemporaryDirectory();
    final name = tournament.name
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .toLowerCase();
    final scope = _match == null ? 'overall' : 'match_$_match';
    return File('${directory.path}/${name}_$scope.png').writeAsBytes(bytes);
  }

  Future<void> _openShareSheet(Tournament tournament, File file) async {
    try {
      final button = _shareKey.currentContext?.findRenderObject() as RenderBox?;
      final hashtag = GameInfo.of(tournament.gameCategory).hashtag;
      await AdService.duringExternalFlow(
        () => SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            text: _match == null
                ? 'Overall standings for ${tournament.name} $hashtag #Esports'
                : 'Match $_match results for ${tournament.name} $hashtag #Esports',
            // iPads anchor the share popover to this.
            sharePositionOrigin: button == null
                ? null
                : button.localToGlobal(Offset.zero) & button.size,
          ),
        ),
      );
      if (mounted) setState(() => _sharing = false);
    } catch (_) {
      _shareFailed();
    }
  }

  void _shareFailed() {
    if (!mounted) return;
    setState(() => _sharing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Couldn\'t create the image. Check your free storage and try again.',
        ),
      ),
    );
  }

  // --- Next round ---

  void _startNextRound(
    TournamentViewModel viewModel,
    Tournament tournament,
    List<TeamStats> overall,
  ) {
    final ids = viewModel.qualifiedTeamIds(tournament, overall);
    final qualified = [
      for (final s in overall)
        if (ids.contains(s.team.id)) s.team,
    ];
    if (qualified.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tournament.qualifyCount == null
                ? 'This tournament has no qualification rule.'
                : 'No teams have qualified yet. Enter at least one match first.',
          ),
        ),
      );
      return;
    }
    showAppSheet<void>(
      context,
      title: 'Start the next round',
      builder: (_) =>
          _NextRoundForm(tournament: tournament, qualified: qualified),
    );
  }
}

/// Repeated diagonal "PREVIEW" over designs that still need Pro.
class _PreviewMark extends StatelessWidget {
  const _PreviewMark();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(child: CustomPaint(painter: BoardArt(_paint))),
      ),
    );
  }

  static void _paint(Canvas canvas, Size size) {
    TextPainter text(Paint paint) => TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: 'PREVIEW',
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontWeight: FontWeight.w800,
          fontSize: 76,
          letterSpacing: 6,
          foreground: paint,
        ),
      ),
    )..layout();
    // Light fill and dark outline, so it shows on any design.
    final outline = text(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x66000000),
    );
    final fill = text(Paint()..color = const Color(0x59FFFFFF));
    for (var y = 200.0; y < size.height; y += 250) {
      canvas.save();
      canvas.translate(size.width / 2, y);
      canvas.rotate(-0.38);
      final at = Offset(-fill.width / 2, -fill.height / 2);
      fill.paint(canvas, at);
      outline.paint(canvas, at);
      canvas.restore();
    }
  }
}

class _NextRoundForm extends StatefulWidget {
  final Tournament tournament;
  final List<Team> qualified;
  const _NextRoundForm({required this.tournament, required this.qualified});

  @override
  State<_NextRoundForm> createState() => _NextRoundFormState();
}

class _NextRoundFormState extends State<_NextRoundForm> {
  late final _name = TextEditingController(
    text: '${widget.tournament.name} - Next Round',
  );
  final _matches = TextEditingController(text: '5');
  String _format = 'classic';
  bool _creating = false;

  @override
  void dispose() {
    _name.dispose();
    _matches.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() => _creating = true);
    await context.read<TournamentViewModel>().createNextRound(
      from: widget.tournament,
      qualified: widget.qualified,
      name: name,
      numberOfMatches: (int.tryParse(_matches.text) ?? 5).clamp(1, 50),
      format: _format,
    );
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const TeamManagementScreen()),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.qualified.length} qualified teams move on with their names and logos.',
          style: AppText.body.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          style: AppText.body,
          decoration: const InputDecoration(labelText: 'Tournament name'),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final (id, label) in const [
              ('classic', 'One lobby'),
              ('group_fixtures', 'Two groups'),
            ]) ...[
              Expanded(
                child: SelectTile(
                  selected: _format == id,
                  onTap: () => setState(() => _format = id),
                  child: Text(label, textAlign: TextAlign.center),
                ),
              ),
              if (id == 'classic') const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(child: Text('Matches', style: AppText.section)),
            CountField(
              controller: _matches,
              label: 'matches',
              min: 1,
              max: 50,
              onChanged: (_) {},
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _creating ? null : _create,
          child: const Text('Create next round'),
        ),
      ],
    );
  }
}
