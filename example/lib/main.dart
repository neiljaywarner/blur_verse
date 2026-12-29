import 'package:blur_verse/blur_verse.dart';
import 'package:material_ui/material_ui.dart';

/// Public-domain KJV sample used by the demo and integration tests.
const String kSampleReference = 'Psalm 46:1';

/// Public-domain KJV wording of [kSampleReference].
const String kSampleVerse = 'God is our refuge and strength, a very present help in trouble.';

/// Same verse split across two lines for line-unit practice.
const String kSampleVerseLines = 'God is our refuge and strength,\na very present help in trouble.';

void main() {
  runApp(const BlurVerseExampleApp());
}

/// Demo app for progressive verse blurring.
class BlurVerseExampleApp extends StatefulWidget {
  /// Creates the example app.
  const BlurVerseExampleApp({super.key});

  @override
  State<BlurVerseExampleApp> createState() => _BlurVerseExampleAppState();
}

class _BlurVerseExampleAppState extends State<BlurVerseExampleApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blur Verse',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F4E79)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1F4E79),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: BlurVerseDemoPage(
        themeMode: _themeMode,
        onToggleTheme: () {
          setState(() {
            _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
          });
        },
      ),
    );
  }
}

/// Interactive blur demo for Psalm 46:1.
class BlurVerseDemoPage extends StatefulWidget {
  /// Creates the demo page.
  const BlurVerseDemoPage({super.key, required this.themeMode, required this.onToggleTheme});

  /// Current theme mode.
  final ThemeMode themeMode;

  /// Switches light and dark themes.
  final VoidCallback onToggleTheme;

  @override
  State<BlurVerseDemoPage> createState() => _BlurVerseDemoPageState();
}

class _BlurVerseDemoPageState extends State<BlurVerseDemoPage> {
  late final BlurVerseController _controller;
  BlurUnit _unit = BlurUnit.word;
  BlurSelectionMode _selectionMode = BlurSelectionMode.random;
  bool _keepFirstLetter = false;

  String get _text => _unit == BlurUnit.line ? kSampleVerseLines : kSampleVerse;

  int _unitCountFor(String text, BlurUnit unit) {
    if (text.isEmpty) {
      return 0;
    }
    if (unit == BlurUnit.line) {
      return text.split('\n').where((line) => line.isNotEmpty).length;
    }
    return RegExp(r'\S+').allMatches(text).length;
  }

  @override
  void initState() {
    super.initState();
    _controller = BlurVerseController()..addListener(_handleControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _handleControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _updateConfig(VoidCallback update) {
    setState(update);
    // BlurVerse syncs the controller during its own rebuild, which happens
    // after this page reads the blur level. Refresh once more so the label
    // matches the new unit count.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleControllerChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = _controller.blurLevel;
    final maxLevel = _controller.maxBlurLevel > 0
        ? _controller.maxBlurLevel
        : _unitCountFor(_text, _unit);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blur Verse'),
        actions: <Widget>[
          IconButton(
            key: const Key('toggle-theme'),
            tooltip: 'Toggle theme',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.themeMode == ThemeMode.light ? Icons.dark_mode : Icons.light_mode),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Text(kSampleReference, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Blur more hides another word. Tap a blurred word to peek.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: BlurVerse(
                  key: const Key('example-verse'),
                  text: _text,
                  controller: _controller,
                  unit: _unit,
                  selectionMode: _selectionMode,
                  keepFirstLetter: _keepFirstLetter,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(height: 1.45, fontSize: 32),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Blur level $level of $maxLevel',
              key: const Key('blur-level'),
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                FilledButton(
                  key: const Key('blur-more'),
                  onPressed: _controller.blurMore,
                  child: const Text('Blur more'),
                ),
                FilledButton.tonal(
                  key: const Key('blur-less'),
                  onPressed: _controller.blurLess,
                  child: const Text('Blur less'),
                ),
                OutlinedButton(
                  key: const Key('reveal-all'),
                  onPressed: _controller.revealAll,
                  child: const Text('Reveal all'),
                ),
                OutlinedButton(
                  key: const Key('reset'),
                  onPressed: _controller.reset,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Selection mode', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: const Key('mode-random'),
                  label: const Text('Random'),
                  selected: _selectionMode == BlurSelectionMode.random,
                  onSelected: (_) => _updateConfig(() => _selectionMode = BlurSelectionMode.random),
                ),
                ChoiceChip(
                  key: const Key('mode-every-other'),
                  label: const Text('Every other'),
                  selected: _selectionMode == BlurSelectionMode.everyOther,
                  onSelected: (_) =>
                      _updateConfig(() => _selectionMode = BlurSelectionMode.everyOther),
                ),
                ChoiceChip(
                  key: const Key('mode-trailing'),
                  label: const Text('Line-up reveal'),
                  selected: _selectionMode == BlurSelectionMode.trailing,
                  onSelected: (_) =>
                      _updateConfig(() => _selectionMode = BlurSelectionMode.trailing),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Hide by', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <Widget>[
                ChoiceChip(
                  key: const Key('unit-word'),
                  label: const Text('Words'),
                  selected: _unit == BlurUnit.word,
                  onSelected: (_) => _updateConfig(() => _unit = BlurUnit.word),
                ),
                ChoiceChip(
                  key: const Key('unit-line'),
                  label: const Text('Lines'),
                  selected: _unit == BlurUnit.line,
                  onSelected: (_) => _updateConfig(() => _unit = BlurUnit.line),
                ),
              ],
            ),
            SwitchListTile(
              key: const Key('first-letter-hint'),
              title: const Text('Keep first letter visible'),
              value: _keepFirstLetter,
              onChanged: (value) => _updateConfig(() => _keepFirstLetter = value),
            ),
          ],
        ),
      ),
    );
  }
}
