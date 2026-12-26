/// `replica/schema.sql` dosyasını tek tek SQL ifadelerine böler.
///
/// Noktalı virgüller string sabitleri, yorumlar ve `CREATE TRIGGER ... BEGIN
/// ... END;` gövdeleri içinde bölme yapmamalıdır.
library;

List<String> splitSqlStatements(String sql) {
  final List<String> statements = <String>[];
  final StringBuffer current = StringBuffer();
  bool inSingle = false;
  bool inDouble = false;
  bool inLineComment = false;
  bool inBlockComment = false;
  bool inTrigger = false;
  int triggerDepth = 0;
  String lastWord = '';
  String word = '';

  void flushWord() {
    if (word.isEmpty) return;
    final String upper = word.toUpperCase();
    if (upper == 'BEGIN' && inTrigger) {
      triggerDepth++;
    } else if (upper == 'END' && inTrigger && triggerDepth > 0) {
      triggerDepth--;
    }
    lastWord = upper;
    word = '';
  }

  for (int i = 0; i < sql.length; i++) {
    final String ch = sql[i];
    final String? next = i + 1 < sql.length ? sql[i + 1] : null;

    if (inLineComment) {
      current.write(ch);
      if (ch == '\n') inLineComment = false;
      continue;
    }
    if (inBlockComment) {
      current.write(ch);
      if (ch == '*' && next == '/') {
        current.write(next);
        i++;
        inBlockComment = false;
      }
      continue;
    }
    if (inSingle) {
      current.write(ch);
      if (ch == "'") {
        if (next == "'") {
          current.write(next);
          i++;
        } else {
          inSingle = false;
        }
      }
      continue;
    }
    if (inDouble) {
      current.write(ch);
      if (ch == '"') {
        if (next == '"') {
          current.write(next);
          i++;
        } else {
          inDouble = false;
        }
      }
      continue;
    }

    if (ch == '-' && next == '-') {
      flushWord();
      inLineComment = true;
      current.write(ch);
      current.write(next);
      i++;
      continue;
    }
    if (ch == '/' && next == '*') {
      flushWord();
      inBlockComment = true;
      current.write(ch);
      current.write(next);
      i++;
      continue;
    }
    if (ch == "'") {
      flushWord();
      inSingle = true;
      current.write(ch);
      continue;
    }
    if (ch == '"') {
      flushWord();
      inDouble = true;
      current.write(ch);
      continue;
    }

    if (RegExp(r'[A-Za-z_]').hasMatch(ch)) {
      word += ch;
      current.write(ch);
      continue;
    }
    if (word.isNotEmpty) {
      flushWord();
    }
    if (ch == ';') {
      current.write(ch);
      if (!inTrigger || triggerDepth == 0) {
        _addStatement(current.toString(), statements);
        current.clear();
        inTrigger = false;
        lastWord = '';
      }
      continue;
    }
    current.write(ch);
    // CREATE TRIGGER ifadesi başladığında gövde takibini aç.
    if (!inTrigger && lastWord == 'TRIGGER') {
      inTrigger = true;
    }
  }
  flushWord();
  _addStatement(current.toString(), statements);
  return statements;
}

void _addStatement(String text, List<String> out) {
  // Yalnızca yorum veya boşluk içeren parçaları at.
  final String stripped = text
      .replaceAll(RegExp(r'--[^\n]*'), '')
      .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
      .trim();
  if (stripped.isEmpty || stripped == ';') return;
  out.add(text.trim());
}
