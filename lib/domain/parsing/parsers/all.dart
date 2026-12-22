import '../parser.dart';

/// Every shipped parser, in priority order. Empty until real samples arrive:
/// plan §0 and §5.3 forbid writing a parser without them. Each parser added
/// here must have fixtures in `test/fixtures/<parser_id>/`.
final List<TxnParser> allParsers = <TxnParser>[];
