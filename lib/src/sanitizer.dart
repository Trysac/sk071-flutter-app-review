const int _slash = 0x2F;
const int _star = 0x2A;
const int _backslash = 0x5C;
const int _dollar = 0x24;
const int _lbrace = 0x7B;
const int _rbrace = 0x7D;
const int _newline = 0x0A;
const int _carriage = 0x0D;
const int _space = 0x20;
const int _quoteSingle = 0x27;
const int _quoteDouble = 0x22;
const int _rawMarker = 0x72;

/// Replaces comments and string literals of [source] with spaces.
///
/// The result has the same length and the same line breaks as [source], so offsets and line numbers stay valid.
String sanitizeDart(String source) {
  final units = source.codeUnits;
  final n = units.length;
  final out = List<int>.of(units);
  var i = 0;
  while (i < n) {
    final c = units[i];
    if (c == _slash && i + 1 < n && units[i + 1] == _slash) {
      final end = _lineEnd(units, i);
      _blank(out, i, end);
      i = end;
    } else if (c == _slash && i + 1 < n && units[i + 1] == _star) {
      final end = _blockEnd(units, i);
      _blank(out, i, end);
      i = end;
    } else if (_startsString(units, i)) {
      final end = _stringEnd(units, i);
      _blank(out, i, end);
      i = end;
    } else {
      i++;
    }
  }
  return String.fromCharCodes(out);
}

bool _isQuote(int c) => c == _quoteSingle || c == _quoteDouble;

bool _isWord(int c) {
  return (c >= 0x30 && c <= 0x39) || (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A) || c == 0x5F;
}

bool _startsString(List<int> u, int i) {
  if (_isQuote(u[i])) {
    return true;
  }
  return u[i] == _rawMarker && i + 1 < u.length && _isQuote(u[i + 1]) && (i == 0 || !_isWord(u[i - 1]));
}

int _lineEnd(List<int> u, int from) {
  var i = from;
  while (i < u.length && u[i] != _newline) {
    i++;
  }
  return i;
}

int _blockEnd(List<int> u, int from) {
  var depth = 1;
  var i = from + 2;
  while (i < u.length && depth > 0) {
    if (u[i] == _slash && i + 1 < u.length && u[i + 1] == _star) {
      depth++;
      i += 2;
    } else if (u[i] == _star && i + 1 < u.length && u[i + 1] == _slash) {
      depth--;
      i += 2;
    } else {
      i++;
    }
  }
  return i > u.length ? u.length : i;
}

int _skipInterpolation(List<int> u, int brace) {
  var depth = 0;
  for (var k = brace; k < u.length; k++) {
    if (u[k] == _lbrace) {
      depth++;
    } else if (u[k] == _rbrace) {
      depth--;
      if (depth == 0) {
        return k + 1;
      }
    }
  }
  return u.length;
}

int _stringEnd(List<int> u, int start) {
  final n = u.length;
  var i = start;
  var raw = false;
  if (u[i] == _rawMarker) {
    raw = true;
    i++;
  }
  final quote = u[i];
  final triple = i + 2 < n && u[i + 1] == quote && u[i + 2] == quote;
  i += triple ? 3 : 1;
  while (i < n) {
    final c = u[i];
    if (!raw && c == _backslash) {
      i += 2;
      continue;
    }
    if (!raw && c == _dollar && i + 1 < n && u[i + 1] == _lbrace) {
      i = _skipInterpolation(u, i + 1);
      continue;
    }
    if (c == quote) {
      if (!triple) {
        return i + 1;
      }
      if (i + 2 < n && u[i + 1] == quote && u[i + 2] == quote) {
        return i + 3;
      }
    } else if (c == _newline && !triple) {
      return i;
    }
    i++;
  }
  return n;
}

void _blank(List<int> out, int from, int to) {
  final end = to > out.length ? out.length : to;
  for (var k = from; k < end; k++) {
    if (out[k] != _newline && out[k] != _carriage) {
      out[k] = _space;
    }
  }
}
