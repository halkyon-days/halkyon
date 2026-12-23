import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';

/// How many threads of reports and suggestions and discussions of the
/// person's inbox have something new, for the Profile tab's badge; each 0
/// while the instance can't tell it (offline, or a person without an
/// identity, who has no inbox).
class InboxCountBloc(
  final FeedbackRepository _feedback,
  final DiscussionRepository _discussions,
) extends Bloc<InboxCountEvent, int> {
  this : super(0) {
    on<InboxCountEventRefreshed>((event, emit) async {
      Future<int> counted(Future<int> Function() count) async {
        try {
          return await count();
        } on Object {
          // Nothing to count now; the next refresh tries again.
          return 0;
        }
      }

      emit(
        await counted(_feedback.unseen) + await counted(_discussions.unseen),
      );
    });
  }
}

/// What happens to the count.
sealed class const InboxCountEvent();

/// Count anew: at start, when the inbox was read or acted on.
final class const InboxCountEventRefreshed() extends InboxCountEvent;
