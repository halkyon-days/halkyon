/// The steps of an export (decided 9 Nov 2026): reading the studysets and
/// what is in them, gathering the files their content names (an archive's;
/// Markdown gathers them as it reads), and packing the zip.
enum ExportStage() {
  reading,
  gathering,
  packing,
}

/// Tells how far an export's [stage] got: [done] of [total], and what it
/// is working on, [item], where it says.
typedef ExportProgress = void Function(
  ExportStage stage,
  int done,
  int total, {
  String? item,
});
