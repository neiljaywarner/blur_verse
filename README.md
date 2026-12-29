# blur_verse

Progressive, accessible text blurring for Scripture memorization and other
practice text. Words or lines hide in a stable order, and a higher blur level
only hides more of the same selection.

![Blur Verse demo](doc/blur_verse_demo.gif)

## Features

- `BlurVerse` widget and optional `BlurVerseController`
- Deterministic, seedable selection so rebuilds keep the same units hidden
- Progressive hiding: each level is a superset of the previous level
- Modes for random words, every-other words, and trailing line-up reveal
- Optional first-letter hints
- Tap-to-peek and press-and-hold peek
- Screen-reader labels that hide the original words by default
- Reduced-motion support, text scaling, RTL, and light or dark text styles
- No third-party runtime dependencies and no analytics

## Install

Version `0.0.2` is published to the Forgejo Pub registry. A later `2.x` release
is planned for pub.dev; the package layout already follows pub.dev conventions.

Consumers need a read token for the private registry:

```bash
export FORGEJO_PUB_TOKEN=...   # read:package scope
dart pub token add https://pub.refugesite.com/api/packages/refuge/pub --env-var=FORGEJO_PUB_TOKEN
```

Then depend on the hosted package:

```yaml
dependencies:
  blur_verse:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.0.2
```

## Usage

```dart
import 'package:blur_verse/blur_verse.dart';
import 'package:flutter/material.dart';

class VersePractice extends StatefulWidget {
  const VersePractice({super.key, required this.verse});

  final String verse;

  @override
  State<VersePractice> createState() => _VersePracticeState();
}

class _VersePracticeState extends State<VersePractice> {
  final BlurVerseController controller = BlurVerseController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        BlurVerse(
          text: widget.verse,
          controller: controller,
          blurSigma: 3.2,
          seed: 1,
        ),
        Row(
          children: <Widget>[
            TextButton(onPressed: controller.blurMore, child: const Text('Blur more')),
            TextButton(onPressed: controller.blurLess, child: const Text('Blur less')),
            TextButton(onPressed: controller.revealAll, child: const Text('Reveal all')),
          ],
        ),
      ],
    );
  }
}
```

`BlurVerse` also works without a controller. Pass `blurredFraction` from `0.0`
to `1.0` and the widget keeps its own state.

## API

| Type | Role |
| --- | --- |
| `BlurVerse` | Renders caller-supplied text with progressive blurring |
| `BlurVerseController` | `blurMore`, `blurLess`, `revealNext`, `revealAll`, `reset`, peek helpers |
| `BlurUnit` | Hide by `word` or `line` |
| `BlurSelectionMode` | `random`, `everyOther`, or `trailing` |
| `BlurPeekMode` | `tapToggle`, `pressAndHold`, or `disabled` |

Useful `BlurVerse` parameters:

- `blurSigma` controls blur strength
- `seed` keeps random selection stable
- `keepFirstLetter` leaves a one-letter hint
- `peekDuration` sets how long a tap peek stays visible
- `onChanged` reports level and peek updates so an app can log its own events
- `revealHiddenTextInSemantics` defaults to `false`

The package does not bundle Bible text. The example uses the public-domain KJV
wording of Psalm 46:1.

## Example

```bash
cd example
flutter run
```

## Publishing

Do not commit `publish_to`; that would block a later pub.dev release. Publish
`0.0.2` to Forgejo with:

```bash
export FORGEJO_PUB_TOKEN=...   # write:package,read:package
bash tool/publish_to_forgejo.sh
```

The helper registers the token in a temporary `PUB_CACHE` and treats an already
published version as success. Tag `v0.0.2` only after the token is available as
the `FORGEJO_PUB_TOKEN` repository secret.

## License

MIT. Copyright Neil Jay Warner.
