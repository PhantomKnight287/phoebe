/// A small RFC 4180 CSV reader: quoted fields, doubled quotes, commas and
/// newlines inside quotes, CRLF or LF line ends. Pure Dart.
List<List<String>> parseCsv(String text) {
  final List<List<String>> rows = <List<String>>[];
  List<String> row = <String>[];
  final StringBuffer field = StringBuffer();
  bool quoted = false;
  bool any = false;
  int i = 0;
  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    rows.add(row);
    row = <String>[];
    any = false;
  }

  while (i < text.length) {
    final String c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        quoted = false;
      } else {
        field.write(c);
      }
      i++;
      continue;
    }
    switch (c) {
      case '"':
        quoted = true;
        any = true;
      case ',':
        endField();
        any = true;
      case '\r':
        break;
      case '\n':
        endRow();
      default:
        field.write(c);
        any = true;
    }
    i++;
  }
  if (any || field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}
