/// Severity of a finding, from most to least severe.
enum Severity {
  /// A resource leak or a runtime risk.
  error,

  /// A performance or accessibility problem.
  warning,

  /// A scope hint worth a look.
  info;

  /// Returns the severity named [value], or null when there is none.
  static Severity? parse(String value) {
    for (final severity in Severity.values) {
      if (severity.name == value) {
        return severity;
      }
    }
    return null;
  }
}

/// One review finding.
class Finding {
  /// Creates a finding.
  const Finding({
    required this.rule,
    required this.severity,
    required this.file,
    required this.line,
    required this.message,
  });

  /// Rule id such as `SK071-R03`.
  final String rule;

  /// Severity of the rule.
  final Severity severity;

  /// File the finding belongs to.
  final String file;

  /// One-based line number.
  final int line;

  /// Message including the suggested fix.
  final String message;

  /// JSON representation with a fixed key order.
  Map<String, Object> toJson() => <String, Object>{
    'rule': rule,
    'severity': severity.name,
    'file': file,
    'line': line,
    'message': message,
  };
}

/// Orders findings by line, then rule id, then message.
int compareFindings(Finding a, Finding b) {
  final byLine = a.line.compareTo(b.line);
  if (byLine != 0) {
    return byLine;
  }
  final byRule = a.rule.compareTo(b.rule);
  if (byRule != 0) {
    return byRule;
  }
  return a.message.compareTo(b.message);
}
