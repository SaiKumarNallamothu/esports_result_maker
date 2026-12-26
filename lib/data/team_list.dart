/// Reads team names out of a slot list pasted from a chat.
///
/// Handles "1. Soul", "Slot 3 - GodLike", "*04) Orangutan*" and plain lines.
/// When most lines are numbered, the rest are treated as headings and dropped.
List<String> parseTeamNames(String text) {
  final number = RegExp(
    r'^[\s*_~•▪#\-–—\[(]*(?:slot\s*(?:no\.?)?\s*[:#\-]?\s*\d{1,3}\b[\s.):\-–—|\]]*|\d{1,3}\s*[.):\-–—|\]]+\s*)',
    caseSensitive: false,
  );
  final numbered = <String>[];
  final plain = <String>[];
  var numberedLines = 0;

  for (final line in text.split(RegExp(r'[\r\n]+'))) {
    if (line.trim().isEmpty) continue;
    final match = number.firstMatch(line);
    if (match != null) numberedLines++;
    final name = (match == null ? line : line.substring(match.end))
        .replaceAll(RegExp(r'^[\s*_~•▪\-–—]+|[\s*_~]+$'), '');
    if (name.isEmpty) continue;
    plain.add(name);
    if (match != null) numbered.add(name);
  }
  return numberedLines >= 2 && numberedLines * 2 >= plain.length
      ? numbered
      : plain;
}
