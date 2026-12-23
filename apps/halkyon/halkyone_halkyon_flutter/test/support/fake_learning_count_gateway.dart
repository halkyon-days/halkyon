import 'package:halkyone_halkyon_flutter/src/feature/explore/data/learning_count_gateway.dart';

/// [LearningCountGateway] in memory: what the instance would keep.
class FakeLearningCountGateway() implements LearningCountGateway {
  /// Whether the instance counts the person.
  bool isCounted = false;

  /// The copies last reported, kept only while counted, as the instance
  /// keeps them.
  Map<String, Set<String>>? reported;

  @override
  Future<bool> counted() async => isCounted;

  @override
  Future<void> setCounted({required bool counted}) async {
    isCounted = counted;
    if (!counted) {
      reported = null;
    }
  }

  @override
  Future<void> reportCopies(Map<String, Set<String>> copies) async {
    if (isCounted) {
      reported = copies;
    }
  }
}
