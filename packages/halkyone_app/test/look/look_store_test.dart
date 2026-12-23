import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late StoredDocument file;

  setUp(() => file = MemoryDocumentShelf().document('look.json'));

  test("the device's look before anything is kept", () async {
    expect(await DocumentLookStore(file).read(), const Look());
  });

  test('keeps the appearance and language for the next start', () async {
    const look = Look(appearance: Appearance.dark, language: 'de');
    await DocumentLookStore(file).write(look);

    expect(await DocumentLookStore(file).read(), look);

    await DocumentLookStore(file)
        .write(const Look(appearance: Appearance.light));
    expect(
      await DocumentLookStore(file).read(),
      const Look(appearance: Appearance.light),
    );
  });

  test('keeps the sidebar open or closed (decided 10 Nov 2026), the '
      'appearance and language as they were', () async {
    const look = Look(appearance: Appearance.dark, sidebarOpen: true);
    await DocumentLookStore(file).write(look);
    expect(await DocumentLookStore(file).read(), look);

    final cubit = await LookCubit.open(DocumentLookStore(file));
    addTearDown(cubit.close);
    await cubit.chooseSidebar(open: false);
    expect(
      await DocumentLookStore(file).read(),
      const Look(appearance: Appearance.dark),
    );
    await cubit.chooseLanguage('de');
    expect(cubit.state.sidebarOpen, isFalse);
  });

  test("keeps the sidebar's folded sections (decided 17 Nov 2026), the rest "
      'as it was', () async {
    final cubit = await LookCubit.open(DocumentLookStore(file));
    addTearDown(cubit.close);
    await cubit.chooseSidebar(open: true);
    await cubit.foldSidebarSection('favorites', folded: true);
    await cubit.foldSidebarSection('projects', folded: true);
    await cubit.foldSidebarSection('favorites', folded: false);

    const look = Look(sidebarOpen: true, foldedSidebarSections: {'projects'});
    expect(cubit.state, look);
    expect(await DocumentLookStore(file).read(), look);
    await cubit.chooseAppearance(Appearance.dark);
    expect(cubit.state.foldedSidebarSections, {'projects'});
  });

  test('a file from before the sidebar reads it closed', () async {
    await file.write('{"appearance": "light"}');
    expect(
      await DocumentLookStore(file).read(),
      const Look(appearance: Appearance.light),
    );
  });

  test("a damaged file or an unknown value reads as the device's", () async {
    await file.write('{"appearance": "dark", ');
    expect(await DocumentLookStore(file).read(), const Look());

    await file.write('[1, 2]');
    expect(await DocumentLookStore(file).read(), const Look());

    await file.write('{"appearance": "sepia", "language": 7}');
    expect(await DocumentLookStore(file).read(), const Look());
  });

  test('a look means a theme mode and a locale', () {
    expect(const Look().themeMode, ThemeMode.system);
    expect(const Look().locale, isNull);
    expect(const Look(appearance: Appearance.dark).themeMode, ThemeMode.dark);
    expect(const Look(appearance: Appearance.light).themeMode, ThemeMode.light);
    expect(const Look(language: 'de').locale, const Locale('de'));
    expect(const Look(language: 'en-US').locale, const Locale('en', 'US'));
    expect(
      const Look(appearance: Appearance.dark, language: 'de').settings,
      (themeMode: ThemeMode.dark, locale: const Locale('de')),
    );
  });

  test('a choice applies at once and is kept', () async {
    final store = MemoryLookStore();
    final cubit = await LookCubit.open(store);
    addTearDown(cubit.close);

    await cubit.chooseAppearance(Appearance.dark);
    await cubit.chooseLanguage('de');

    expect(
      cubit.state,
      const Look(appearance: Appearance.dark, language: 'de'),
    );
    expect(store.look, cubit.state);

    await cubit.chooseLanguage(null);
    expect(store.look, const Look(appearance: Appearance.dark));
  });

  test("keeps the reading typeface and wider spacing (Halkyon's ADR 0060), "
      'and reads a look kept before them as Noto Sans without', () async {
    const look = Look(
      appearance: Appearance.dark,
      readingTypeface: ReadingTypeface.openDyslexic,
      widerSpacing: true,
    );
    await DocumentLookStore(file).write(look);
    expect(await DocumentLookStore(file).read(), look);
    expect(
      (await DocumentLookStore(file).read()).reading,
      const ReadingLook(
        typeface: ReadingTypeface.openDyslexic,
        widerSpacing: true,
      ),
    );

    await file.write('{"appearance":"light"}');
    expect(
      await DocumentLookStore(file).read(),
      const Look(appearance: Appearance.light),
    );
    await file.write('{"typeface":"comicSans"}');
    expect(
      (await DocumentLookStore(file).read()).readingTypeface,
      ReadingTypeface.noto,
    );
  });
}
