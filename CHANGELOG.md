## 0.0.2

* Extract the blur-reveal prototype into a reusable Flutter package.
* Add `BlurVerse` and `BlurVerseController` with progressive, seedable hiding.
* Keep word and line selection stable across rebuilds; raising the blur level
  only hides additional units.
* Support random, every-other, and trailing selection, plus an optional
  first-letter hint.
* Add tap-to-peek, press-and-hold peek, and configurable peek duration.
* Hide blurred text from screen readers by default and respect reduced motion.
* Use Flutter's built-in image blur; the package has no third-party runtime
  dependencies and collects no analytics.

## 0.0.1

* Initial 2022 Flutter prototype that randomly blurred words in a sample phrase.
