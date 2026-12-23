import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';

/// The person's deletions of PDFs, which can be undone for a moment (see
/// [DelayedDeletions]); once the time to undo is over, the PDF is blanked
/// and deleted with its reading, and its file unless another PDF has it.
class PdfDeletions(PdfSourceRepository pdfs, {super.undoWindow})
    extends DelayedDeletions {
  this : super(pdfs.delete, logName: 'PDFs');
}
