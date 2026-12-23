import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

/// Japanese's dictionaries on this device (ADR 0012): with them, lines are
/// cut into words and looked up here, and their text never leaves it. On a
/// device `FileDeviceDictionaries`; in a browser [NoDeviceDictionaries]
/// (Halkyon's ADR 0046, D16), which looks everything up through the
/// instance.
abstract interface class DeviceDictionaries() {
  /// The language whose dictionaries a device downloads.
  static const language = 'ja';

  /// Where they stand now.
  DeviceDictionaryStatus get status;

  /// Where they stand, each time that changes.
  Stream<DeviceDictionaryStatus> get changes;

  /// Whether lines in [dictionary] are cut and looked up on the device: it
  /// is the instance's Japanese dictionary the device holds.
  bool covers(Dictionary dictionary);

  /// The files the instance offers devices; none when it offers none, or
  /// can't be reached.
  Future<List<DeviceFile>> offered();

  /// Notes that the person answered the offer to download them, which is
  /// then made no more on this device; downloads them if they [agreed].
  Future<void> answer({required bool agreed});

  /// Downloads the dictionaries the instance offers, those the device holds
  /// already left as they are, and installs them; the one under way when
  /// one is. A failure leaves what was installed, and says so in [status].
  Future<void> download();

  /// Removes the dictionaries from the device: lines are then looked up
  /// through the instance again.
  Future<void> remove();

  /// [sentences], each cut into the words of [dictionary] on the device;
  /// null when the device doesn't hold it ([covers]).
  Future<List<List<SentencePart>>?> wordsOf(
    Dictionary dictionary,
    List<String> sentences,
  );

  /// [text], a stretch of a line chosen by hand from [start], looked up as
  /// one word of [dictionary] on the device; null when the device doesn't
  /// hold it.
  Future<SentencePart?> wordOfStretch(
    Dictionary dictionary,
    String text, {
    int start = 0,
  });

  Future<void> dispose();
}

/// [DeviceDictionaries] in a browser (Halkyon's ADR 0046, D16): none, so
/// every line is looked up through the instance, and nothing is offered to
/// download, which hides Settings' card and the Watch screen's offer, as
/// they hide where an instance offers no files.
final class const NoDeviceDictionaries() implements DeviceDictionaries {
  @override
  DeviceDictionaryStatus get status => const DeviceDictionaryStatus();

  @override
  Stream<DeviceDictionaryStatus> get changes => const Stream.empty();

  @override
  bool covers(Dictionary dictionary) => false;

  @override
  Future<List<DeviceFile>> offered() async => const [];

  @override
  Future<void> answer({required bool agreed}) async {}

  @override
  Future<void> download() async {}

  @override
  Future<void> remove() async {}

  @override
  Future<List<List<SentencePart>>?> wordsOf(
    Dictionary dictionary,
    List<String> sentences,
  ) async => null;

  @override
  Future<SentencePart?> wordOfStretch(
    Dictionary dictionary,
    String text, {
    int start = 0,
  }) async => null;

  @override
  Future<void> dispose() async {}
}
