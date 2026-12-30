// Makes the Play Store listing graphics from the real screens.
//
//   flutter test tool/store_screenshots/capture_test.dart
//
// Writes to store_assets/play (or the folder in SHOTS_OUT): phone and tablet
// screenshots at 9:16, the 1024x500 feature graphic and the 512 px icon.
// Nothing here ships in the app, and `flutter test` alone never runs it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:esports_result_maker/data/brand.dart';
import 'package:esports_result_maker/data/models.dart';
import 'package:esports_result_maker/theme/theme.dart';
import 'package:esports_result_maker/views/home_screen.dart';
import 'package:esports_result_maker/views/scoring_presets_screen.dart';
import 'package:esports_result_maker/views/templates/board_data.dart';
import 'package:esports_result_maker/views/templates/board_template.dart';
import 'package:esports_result_maker/views/tournament/create_tournament_screen.dart';
import 'package:esports_result_maker/views/tournament/match_entry_screen.dart';
import 'package:esports_result_maker/views/tournament/result_table_screen.dart';
import 'package:esports_result_maker/widgets/ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../test/support.dart';
import 'demo_data.dart';
import 'png.dart';

final _out = Platform.environment['SHOTS_OUT'] ?? 'store_assets/play';

/// Every screenshot is drawn on this, then exported at the device's ratio.
const _canvas = Size(1080, 1920);
const _frameTop = 392.0;
const _screenHeight = 1456.0;
const _bezel = 14.0;

class Device {
  final String folder;

  /// Screen size in logical pixels.
  final Size screen;
  final double statusBar;
  final double corner;
  final bool camera;

  /// Output pixels per canvas pixel.
  final double export;

  const Device(
    this.folder,
    this.screen, {
    required this.statusBar,
    required this.corner,
    this.camera = false,
    this.export = 1,
  });

  /// Canvas pixels per logical screen pixel.
  double get scale => _screenHeight / screen.height;
}

const _phone = Device('phone', Size(400, 800), statusBar: 32, corner: 66, camera: true);
const _tablet7 = Device('tablet-7-inch', Size(600, 960), statusBar: 26, corner: 40);
const _tablet10 = Device('tablet-10-inch', Size(800, 1280), statusBar: 26, corner: 36, export: 4 / 3);

typedef Art = Future<Widget> Function(WidgetTester tester, Device device);

class Shot {
  final String file;

  /// Two lines. Words between asterisks are yellow.
  final String headline;
  final String sub;
  final Art art;
  final bool onTablets;
  const Shot(this.file, this.headline, this.sub, this.art, {this.onTablets = true});
}

const _nightfall = Brand(name: 'Nightfall League', line: '@nightfall.league');

final _shots = [
  Shot(
    '01-points-table',
    'POINTS TABLES\nTHAT *LOOK PRO*',
    'Share-ready standings for every lobby you run',
    (tester, device) => _screen(tester, device, pro: true, open: () => const ResultTableScreen()),
  ),
  Shot(
    '02-designs',
    '*12 DESIGNS,*\nONE TAP',
    '2 are free. 10 more come with Pro.',
    (tester, device) async => _DesignWall(await _demo()),
  ),
  Shot(
    '03-match-entry',
    'ENTER A MATCH\n*IN SECONDS*',
    'Tap placements, add finishes. Points add up on their own.',
    (tester, device) => _screen(tester, device, open: () => const MatchEntryScreen(initialMatch: 4)),
  ),
  Shot(
    '04-tournaments',
    'EVERY TOURNAMENT\n*IN ONE PLACE*',
    'Pick up at the next match, any day',
    (tester, device) => _screen(tester, device),
  ),
  Shot(
    '05-groups',
    'GROUP STAGES\n*& QUALIFIERS*',
    'Groups meet in turn. Qualified teams are marked for you.',
    (tester, device) => _screen(
      tester,
      device,
      first: 'qualifier',
      pro: true,
      template: 'arctic_blue',
      open: () => const ResultTableScreen(),
    ),
  ),
  Shot(
    '06-scoring',
    'READY-MADE SCORING,\n*OR YOUR OWN*',
    'Built-in point systems, or set your own',
    (tester, device) => _screen(tester, device, open: () => const ScoringPresetsScreen()),
    onTablets: false,
  ),
  Shot(
    '07-your-brand',
    '*YOUR LOGO*\nON EVERY TABLE',
    'Post results under your own name with Pro',
    (tester, device) => _screen(
      tester,
      device,
      first: 'showdown',
      pro: true,
      template: 'champion',
      brand: _nightfall,
      open: () => const ResultTableScreen(),
      then: (tester) async {
        final table = find.byType(SingleChildScrollView).at(1);
        await tester.drag(table, const Offset(0, -2000));
      },
    ),
    onTablets: false,
  ),
  Shot(
    '08-setup',
    'SET UP IN\n*UNDER A MINUTE*',
    'Name it, pick the game and format, add your teams',
    (tester, device) => _screen(
      tester,
      device,
      open: () => const CreateTournamentScreen(),
      then: (tester) async {
        await tester.enterText(find.byType(TextFormField).first, 'Sunday Cup Finals');
        FocusManager.instance.primaryFocus?.unfocus();
      },
    ),
    onTablets: false,
  ),
];

void main() {
  setUpAll(loadAppFonts);

  for (final device in [_phone, _tablet7, _tablet10]) {
    for (final shot in _shots) {
      if (device != _phone && !shot.onTablets) continue;
      testWidgets('${device.folder} ${shot.file}', (tester) async {
        await _withShadows(() async {
          final art = await shot.art(tester, device);
          await _export(
            tester,
            _Poster(headline: shot.headline, sub: shot.sub, art: art),
            size: _canvas,
            ratio: device.export,
            file: '${device.folder}/${shot.file}.png',
          );
        });
      });
    }
  }

  testWidgets('feature graphic', (tester) async {
    await _withShadows(() async {
      await _demo();
      await _export(
        tester,
        _FeatureGraphic(await _demo()),
        size: const Size(1024, 500),
        ratio: 1,
        file: 'feature-graphic-1024x500.png',
      );
    });
  });

  testWidgets('icon', (tester) async {
    await tester.runAsync(() async {
      final bytes = await rootBundle.load('assets/icon/app_icon.jpg');
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(),
        targetWidth: 512,
        targetHeight: 512,
      );
      final image = (await codec.getNextFrame()).image;
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      _write('icon-512.png', png!.buffer.asUint8List());
    });
  });
}

// --- Capturing the app ---

Future<void> _withShadows(Future<void> Function() body) async {
  // Tests paint shadows as hard outlines unless told otherwise, and fail if
  // the flag isn't put back.
  debugDisableShadows = false;
  try {
    await body();
  } finally {
    debugDisableShadows = true;
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  // Images are read and then decoded on real time, which a test only spends
  // when asked to, one step per pump.
  for (var step = 0; step < 3; step++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pumpAndSettle();
  }
}

/// Demo tournaments with the one called [first] opened.
Future<({List<Tournament> all, Tournament open})> _tournaments([String first = 'scrims']) async {
  final all = demoTournaments();
  return (all: all, open: all.firstWhere((t) => t.id == first));
}

Future<BoardData> _demo() async {
  final (:all, :open) = await _tournaments();
  final vm = await startApp(all);
  return BoardData.from(open, vm.leaderboardFor(open));
}

/// Runs the app at the device's size, opens a screen the way a user would,
/// and returns it framed.
Future<Widget> _screen(
  WidgetTester tester,
  Device device, {
  String first = 'scrims',
  bool pro = false,
  String? template,
  Brand? brand,
  Widget Function()? open,
  Future<void> Function(WidgetTester tester)? then,
}) async {
  const density = 3.0;
  final insets = FakeViewPadding(top: device.statusBar * density, bottom: 16 * density);
  tester.view
    ..devicePixelRatio = density
    ..physicalSize = device.screen * density
    ..padding = insets
    ..viewPadding = insets;
  addTearDown(tester.view.reset);

  final (:all, open: active) = await _tournaments(first);
  final vm = await startApp([active, ...all.where((t) => t != active)]);
  // Home lists by date, whichever one is open.
  vm.loadTournaments();
  if (template != null) vm.rememberTemplate(template);
  if (brand != null) {
    await vm.saveBrand(Brand(name: brand.name, line: brand.line, logoPath: await _brandLogo(tester)));
  }
  final service = await startPro(owned: pro);

  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vm),
          ChangeNotifierProvider.value(value: service),
        ],
        child: MaterialApp(
          navigatorKey: navigator,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          home: const HomeScreen(),
        ),
      ),
    ),
  );
  await _settle(tester);
  if (open != null) {
    navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => open()));
    await _settle(tester);
  }
  if (then != null) {
    await then(tester);
    await _settle(tester);
  }

  final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await tester.runAsync(
    () => render.toImage(pixelRatio: device.scale * device.export),
  );
  return _DeviceFrame(device: device, screen: image!);
}

/// A stand-in organizer logo, drawn here so the repository needs no artwork.
Future<String> _brandLogo(WidgetTester tester) async {
  final file = File('${Directory.systemTemp.path}/store_shots_brand_logo.png');
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = 256.0;
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7B4BFF), Color(0xFF1FB6FF)],
        ).createShader(const Rect.fromLTWH(0, 0, size, size)),
    );
    // A crescent: a white disc with a bite out of it.
    canvas.saveLayer(null, Paint());
    canvas.drawCircle(const Offset(118, 128), 72, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(150, 108),
      62,
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    file.writeAsBytesSync(png!.buffer.asUint8List());
  });
  return file.path;
}

Future<void> _export(
  WidgetTester tester,
  Widget child, {
  required Size size,
  required double ratio,
  required String file,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = FakeViewPadding.zero
    ..viewPadding = FakeViewPadding.zero;
  addTearDown(tester.view.reset);

  final boundary = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: MediaQuery.withNoTextScaling(child: child),
      ),
    ),
  );
  await _settle(tester);

  final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: ratio);
    final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    _write(file, encodeRgbPng(pixels!.buffer.asUint8List(), image.width, image.height));
  });
}

void _write(String file, List<int> bytes) {
  File('$_out/$file')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);
  // ignore: avoid_print
  print('wrote $_out/$file');
}

// --- Artwork around the app ---

const _display = TextStyle(
  fontFamily: AppFonts.display,
  fontWeight: FontWeight.w800,
  fontStyle: FontStyle.italic,
  color: AppColors.text,
  height: 0.98,
);

/// "PLAIN *YELLOW* PLAIN" as spans.
TextSpan _marked(String text) {
  final parts = text.split('*');
  return TextSpan(
    children: [
      for (final (i, part) in parts.indexed)
        TextSpan(
          text: part,
          style: i.isOdd ? const TextStyle(color: AppColors.accent) : null,
        ),
    ],
  );
}

class _Poster extends StatelessWidget {
  final String headline;
  final String sub;
  final Widget art;
  const _Poster({required this.headline, required this.sub, required this.art});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _Backdrop())),
          Positioned.fill(top: _frameTop, child: art),
          Positioned(
            top: 78,
            left: 48,
            right: 48,
            child: Column(
              children: [
                Text.rich(
                  _marked(headline),
                  textAlign: TextAlign.center,
                  style: _display.copyWith(fontSize: 104),
                ),
                const SizedBox(height: 20),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: const TextStyle(
                    fontFamily: AppFonts.body,
                    fontSize: 35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The icon's slashes at both corners and a glow where the device sits.
class _Backdrop extends CustomPainter {
  const _Backdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.6);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(centre, size.longestSide * 0.5, [
          AppColors.accent.withValues(alpha: 0.2),
          AppColors.accent.withValues(alpha: 0),
        ]),
    );
    void slashes(double height) {
      // Half strength, so they sit behind the words instead of competing.
      canvas.saveLayer(null, Paint()..color = const Color(0x80000000));
      const SlashPainter().paint(canvas, Size(size.width, height));
      canvas.restore();
    }

    slashes(size.height * 0.26);
    canvas.translate(size.width, size.height);
    canvas.scale(-1, -1);
    slashes(size.height * 0.36);
  }

  @override
  bool shouldRepaint(_Backdrop old) => false;
}

class _DeviceFrame extends StatelessWidget {
  final Device device;
  final ui.Image screen;
  const _DeviceFrame({required this.device, required this.screen});

  @override
  Widget build(BuildContext context) {
    final scale = device.scale;
    final size = device.screen * scale;
    const ink = Color(0xF2FFFFFF);

    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        padding: const EdgeInsets.all(_bezel - 3),
        decoration: BoxDecoration(
          color: const Color(0xFF050506),
          borderRadius: BorderRadius.circular(device.corner),
          border: Border.all(color: const Color(0xFF3B3B44), width: 3),
          boxShadow: const [
            BoxShadow(color: Color(0xB3000000), blurRadius: 70, offset: Offset(0, 36)),
            BoxShadow(color: Color(0x33FFC61A), blurRadius: 110),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(device.corner - _bezel),
          child: SizedBox.fromSize(
            size: size,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RawImage(
                    image: screen,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 24 * scale,
                  right: 20 * scale,
                  height: device.statusBar * scale,
                  child: Row(
                    children: [
                      Text(
                        '9:41',
                        style: TextStyle(
                          fontFamily: AppFonts.body,
                          fontSize: 13.5 * scale,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.signal_cellular_4_bar, size: 14 * scale, color: ink),
                      SizedBox(width: 5 * scale),
                      Icon(Icons.wifi, size: 15 * scale, color: ink),
                      SizedBox(width: 5 * scale),
                      Icon(Icons.battery_full, size: 15 * scale, color: ink),
                    ],
                  ),
                ),
                if (device.camera)
                  Positioned(
                    top: 10 * scale,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 12 * scale,
                        height: 12 * scale,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF26262C), width: 2),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 6 * scale,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 108 * scale,
                      height: 4 * scale,
                      decoration: BoxDecoration(
                        color: const Color(0xCCFFFFFF),
                        borderRadius: BorderRadius.circular(4 * scale),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One template at [width], with a shadow to lift it off its neighbours.
class _Board extends StatelessWidget {
  final String id;
  final BoardData data;
  final double width;
  const _Board(this.id, this.data, {required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: const Color(0xCC000000),
            blurRadius: width * 0.09,
            offset: Offset(0, width * 0.04),
          ),
        ],
      ),
      child: FittedBox(child: BoardTemplate.byId(id).build(data)),
    );
  }
}

/// All twelve designs as a tilted wall running off the edges.
class _DesignWall extends StatelessWidget {
  final BoardData data;
  const _DesignWall(this.data);

  static const _columns = [
    ['neon_purple', 'classic_gold', 'arctic_blue', 'dropzone'],
    ['broadcast', 'podium', 'matchday', 'split'],
    ['arcade', 'champion', 'inferno', 'minimal_light'],
  ];
  static const _lift = [150.0, 330.0, 60.0];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxWidth: 1500,
              maxHeight: 3600,
              child: Transform.rotate(
                angle: -0.13,
                alignment: const Alignment(0, -0.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, column) in _columns.indexed)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: Transform.translate(
                          offset: Offset(0, -_lift[i]),
                          child: Column(
                            children: [
                              for (final id in column)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 30),
                                  child: _Board(id, data, width: 440),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Lets the wall come out from under the headline.
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 90,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.background, Color(0x000B0B0D)],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Play's 1024x500 banner: the promise on the left, the product on the right.
/// Nothing that matters sits near an edge, because Play crops it per surface.
class _FeatureGraphic extends StatelessWidget {
  final BoardData data;
  const _FeatureGraphic(this.data);

  @override
  Widget build(BuildContext context) {
    Widget board(String id, {required double left, required double top, required double turn}) =>
        Positioned(
          left: left,
          top: top,
          child: Transform.rotate(angle: turn, child: _Board(id, data, width: 230)),
        );

    return Material(
      color: AppColors.background,
      child: ClipRect(
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _Backdrop())),
            board('broadcast', left: 604, top: 100, turn: -0.16),
            board('champion', left: 836, top: 74, turn: 0.14),
            board('classic_gold', left: 712, top: 44, turn: -0.02),
            Positioned(
              left: 64,
              top: 0,
              bottom: 0,
              width: 470,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset('assets/icon/app_icon.jpg', width: 64, height: 64),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        'ESPORTS\nRESULT MAKER',
                        style: _display.copyWith(fontSize: 30, height: 1, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Text.rich(
                    _marked('POINTS TABLES\n*IN SECONDS*'),
                    style: _display.copyWith(fontSize: 80, height: 0.95),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Enter the match. Share the table.',
                    style: TextStyle(
                      fontFamily: AppFonts.body,
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
