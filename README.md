# blur_verse

Progressive, accessible text blurring for Scripture memorization and other
practice text. Words or lines hide in a stable order, and a higher blur level
only hides more of the same selection.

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

The package does not bundle Bible text.

## License

MIT. Copyright Neil Jay Warner.
