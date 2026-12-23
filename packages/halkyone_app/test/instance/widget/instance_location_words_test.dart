import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations_de.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations_en.dart';

void main() {
  final en = HalkyonAppLocalizationsEn();
  final de = HalkyonAppLocalizationsDe();
  const names = {
    'CH': 'Switzerland',
    'DE': 'Germany',
    'GB': 'United Kingdom',
    'US': 'United States',
    'DE-BY': 'Bavaria',
    'GB-SCT': 'Scotland',
    'US-CA': 'California',
  };
  String? words(InstanceLocations locations) =>
      instanceLocationWords(en, locations, names);

  test('data and backups in one place are named once', () {
    expect(
      words(const InstanceLocations(data: 'EU', backups: 'EU')),
      'Data and backups: European Union',
    );
    expect(
      words(const InstanceLocations(data: 'DE-BY', backups: 'DE-BY')),
      'Data and backups: Bavaria, Germany (EU)',
    );
  });

  test('data and backups apart are named a line each', () {
    expect(
      words(const InstanceLocations(data: 'EU', backups: 'CH')),
      'Data: European Union\nBackups: Switzerland',
    );
  });

  test('a member of the European Union says so after its name; another '
      'country is named alone', () {
    expect(words(const InstanceLocations(data: 'DE')), 'Data: Germany (EU)');
    expect(words(const InstanceLocations(data: 'CH')), 'Data: Switzerland');
  });

  test('a subdivision is named with its country, a member of the European '
      'Union saying so', () {
    expect(
      words(const InstanceLocations(data: 'DE-BY')),
      'Data: Bavaria, Germany (EU)',
    );
    expect(
      words(const InstanceLocations(data: 'US-CA')),
      'Data: California, United States',
    );
    expect(
      words(const InstanceLocations(data: 'GB-SCT')),
      'Data: Scotland, United Kingdom',
    );
  });

  test('an instance keeping no backups says so', () {
    expect(
      words(
        const InstanceLocations(
          data: 'CH',
          backups: InstanceLocations.noBackups,
        ),
      ),
      'Data: Switzerland\nNo backups',
    );
  });

  test('what the instance leaves unsaid is left out', () {
    expect(
      words(const InstanceLocations(backups: 'CH')),
      'Backups: Switzerland',
    );
    expect(words(const InstanceLocations()), isNull);
  });

  test('a country or subdivision without a name here goes by its code', () {
    expect(words(const InstanceLocations(data: 'XK')), 'Data: XK');
    expect(
      words(const InstanceLocations(data: 'DE-ZZ')),
      'Data: DE-ZZ, Germany (EU)',
    );
  });

  test('in German too, without the articles some countries take', () {
    expect(
      instanceLocationWords(
        de,
        const InstanceLocations(data: 'EU', backups: 'CH'),
        const {'CH': 'Schweiz'},
      ),
      'Daten: Europäische Union\nSicherungen: Schweiz',
    );
    expect(
      instanceLocationWords(
        de,
        const InstanceLocations(data: 'DE-BY', backups: 'FI'),
        const {'DE': 'Deutschland', 'DE-BY': 'Bayern', 'FI': 'Finnland'},
      ),
      'Daten: Bayern, Deutschland (EU)\nSicherungen: Finnland (EU)',
    );
    expect(
      instanceLocationWords(
        de,
        const InstanceLocations(data: 'US-CA', backups: 'US-CA'),
        const {'US': 'Vereinigte Staaten', 'US-CA': 'Kalifornien'},
      ),
      'Daten und Sicherungen: Kalifornien, Vereinigte Staaten',
    );
  });
}
