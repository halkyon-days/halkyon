import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';

/// The person's card deletions, which can be undone for a moment (see
/// [DelayedDeletions]). Once the time to undo is over, the card's revisions
/// are blanked and it is deleted.
class CardDeletions(CardRepository cards, {super.undoWindow})
    extends DelayedDeletions {
  this : super(cards.deleteById, logName: 'Cards');
}
