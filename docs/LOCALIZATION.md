# Localization

All texts shown by the Flutter screens live in `lib/l10n/*.arb`.

* `app_en.arb` is the template. Every text starts here.
* To add a language, copy `app_en.arb` to `app_<code>.arb` (for example
  `app_es.arb`, `app_pt_BR.arb`, `app_hi.arb`), change `"@@locale"`, and
  translate the values. Keep the keys and the `{placeholders}`.
* `flutter pub get` or `flutter build` generates the Dart code
  (`lib/l10n/app_localizations*.dart`, not committed).
* Use texts in code with `context.l10n.someKey`. Never write a user-facing
  string directly in a widget.
* A language is only shown to users once it is in `lib/l10n/`, so a language
  can be added in one release when it is complete and reviewed by a native
  speaker.

Not covered by these files (still to do):

* The block and pause screens, which are native Android screens, need the
  same texts in `android/app/src/main/res/values-<code>/strings.xml`.
* The Play Store listing, in Play Console, per language.
