import '../../domain/import/axio.dart';
import 'inbox_processor.dart';

/// Import of an Axio expense report CSV (rows dedupe against SMS).
class AxioImportSummary {
  const AxioImportSummary(this.report, this.result);
  final AxioReport report;
  final ImportResult result;

  String describe() {
    final ImportResult r = result;
    final List<String> parts = <String>[
      '${r.newTransactions} new',
      '${r.merged} matched what Phoebe already had',
      if (r.unresolved > 0) '${r.unresolved} left in the debug inbox',
      if (r.alreadyImported > 0) '${r.alreadyImported} repeats skipped',
    ];
    return 'Read ${report.rowCount} rows: ${parts.join(', ')}.';
  }
}

Future<AxioImportSummary> importAxioCsv(InboxProcessor processor, String text) async {
  final AxioReport report = AxioReport.parse(text);
  final ImportResult result = await processor.importMessages(report.messages);
  return AxioImportSummary(report, result);
}
