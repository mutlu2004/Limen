# Limen

Limen is an offline notebook for Android tablets. Write with a stylus, annotate PDFs, and organize your notebooks into folders. Your notes and preferences stay on your device. No account is required.

## Free for noncommercial use

Limen is source-available. You can study it, make changes, and share it for free for noncommercial purposes. Selling the app, adding ads, or charging for features is prohibited. If you distribute a build, make its source available for free under the same terms. See the [Limen Noncommercial License](LICENSE).

Third-party components retain their own licenses, including [pdfrx](third_party/pdfrx/LICENSE), [Phosphor Flutter](third_party/phosphor_flutter/LICENSE), [Inter](assets/fonts/OFL-Inter.txt), and [Noto Sans](assets/fonts/OFL-NotoSans.txt).

## What you can do

- Start with one of 18 page templates, including graph paper, Cornell notes, planners, and music sheets.
- Write, highlight, draw shapes, and add images, text boxes, and sticky notes.
- Bookmark pages, create outlines, and search typed notes and PDF text.
- Export a notebook as a flattened or vector PDF.

## English and Turkish

On first launch, Limen uses Turkish on devices set to Turkish and English on other devices. Existing installations keep their saved language.

To switch to English, open **Hesap ve ayarlar → Uygulama dili → English** in the library. To switch back, choose **Account and settings → App language → Türkçe**. This changes the interface without changing notebook titles, notes, or the template language.

## Run locally

Use Flutter with Dart 3.13 or later and an Android development environment. This project was tested with Flutter 3.47.9 and Dart 3.13.7.

```sh
flutter pub get
flutter run
```

The local packages under `third_party/`, the bundled fonts and artwork under `assets/`, and `replica/schema.sql` are part of the build.

Run the language tests with `flutter test test/app/language_test.dart`. To build an APK for testing, run `flutter build apk --release`. The current Android configuration uses a debug signing key. Configure your own signing key before distributing a production build.

## Contributing

Found a bug or have an idea? [Open an issue](https://github.com/mutlu2004/Limen/issues) with steps to reproduce it, the expected behavior, and your Android version. Remove personal information from screenshots and logs.

To contribute a fix, fork Limen, create a branch, and open a pull request against `main`. Explain the change and how you tested it. For interface changes, check both English and Turkish. Include a regression test when possible.

Please keep local configuration, signing keys, personal notebooks, and compiled APKs out of pull requests.

By submitting a contribution, you agree to license your original contribution under the [project license](LICENSE). Only submit material you have permission to share.

## Third-party notices

The adapted InteractiveViewer in pdfrx retains the [Flutter license](third_party/pdfrx/notices/Flutter-LICENSE.txt). See the [PDFium license](third_party/pdfrx/notices/pdfium/licenses/pdfium.txt), the [Android PDFium binary package license](third_party/pdfrx/notices/pdfium/LICENSE) and its [dependency notices](third_party/pdfrx/notices/pdfium/licenses/) for build 7202. These components retain their own terms independently of Limen.
