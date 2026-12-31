import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/source/line_info.dart';

/// Source ranges and line directives shared by the style fixes.
class BranchText {
  final String source;
  final LineInfo lines;
  final String indent;
  final String eol;

  BranchText(this.source, this.lines, this.indent, this.eol);

  static final _ignore = RegExp(r'^//+ *ignore:');

  bool _sameLine(int a, int b) => lines.getLocation(a).lineNumber == lines.getLocation(b).lineNumber;

  /// The directive covering [token], either above it or at the end of its line.
  Token? lineIgnore(Token token) {
    final line = lines.getLocation(token.offset).lineNumber;
    Token first = token;
    for (Token? previous = first.previous; previous != null; previous = previous.previous) {
      if (previous.isEof || !_sameLine(previous.offset, token.offset)) break;
      first = previous;
    }
    for (Token? current = first; current != null; current = current.next) {
      for (Token? comment = current.precedingComments; comment != null; comment = comment.next) {
        if (comment.type != TokenType.SINGLE_LINE_COMMENT || !_ignore.hasMatch(comment.lexeme)) continue;
        final commentLine = lines.getLocation(comment.offset).lineNumber;
        if (commentLine < line - 1 || commentLine > line) continue;
        final prefix = source.substring(lines.getOffsetOfLine(commentLine - 1), comment.offset);
        final target = prefix.trim().isEmpty ? commentLine + 1 : commentLine;
        if (target == line) return comment;
      }
      if (current.isEof || !_sameLine(current.offset, token.offset)) break;
    }

    return null;
  }

  /// Whether splitting the line between two pieces of code could change suppression.
  bool splitsIgnore(int leftEnd, Token right) => _sameLine(leftEnd, right.offset) && lineIgnore(right) != null;

  /// Removing braces must not retarget a directive on either brace's line.
  bool hasIgnoredBrace(Statement statement) =>
      statement is Block && (lineIgnore(statement.leftBracket) != null || lineIgnore(statement.rightBracket) != null);

  /// The start of an else branch, including a directive for an inline statement.
  /// Returns null when the directive could also cover neighboring code.
  int? elseStart(IfStatement node) {
    final keyword = node.elseKeyword!;
    final branch = node.elseStatement!;
    final next = branch.endToken.next;
    if (hasIgnoredBrace(branch) || next != null && !next.isEof && splitsIgnore(branch.end, next)) return null;
    final directive = lineIgnore(keyword);
    if (directive == null) return keyword.offset;
    if (_sameLine(node.thenStatement.end, keyword.offset) ||
        branch is Block ||
        !_sameLine(keyword.offset, branch.offset)) {
      return null;
    }
    if (directive.offset > keyword.offset) return keyword.offset;
    if (source.substring(keyword.end, branch.offset).trim().isNotEmpty) return null;

    return directive.offset;
  }

  /// The end of any comments on the statement's last line.
  int trailingEnd(Statement statement) => _lastTrailing(statement)?.end ?? statement.end;

  /// Whether moving a statement also moves a line comment after it.
  bool hasLineComment(Statement statement) => _lastTrailing(statement)?.type == TokenType.SINGLE_LINE_COMMENT;

  /// First non-whitespace offset after [offset] on the same line, if any.
  int? followingOnLine(int offset) {
    final next = source.indexOf(RegExp(r'[^ \t\r]'), offset);

    return next == -1 || source[next] == '\n' ? null : next;
  }

  /// Keeps following inline code out of the last moved line comment.
  String protectFollowing(int offset) => followingOnLine(offset) == null ? '' : '$eol$indent';

  /// Whether removing the closing brace leaves a line comment at the end.
  bool endsWithLineComment(Statement statement) {
    if (statement is! Block || _hasLocalDeclarations(statement)) return false;
    Token? last = statement.rightBracket.precedingComments;
    while (last?.next != null) {
      last = last!.next;
    }

    return last?.type == TokenType.SINGLE_LINE_COMMENT;
  }

  Token? _lastTrailing(Statement statement) {
    Token? last;
    int end = statement.end;
    for (
      Token? comment = statement.endToken.next?.precedingComments;
      comment != null && lines.getLocation(comment.offset).lineNumber == lines.getLocation(end).lineNumber;
      comment = comment.next
    ) {
      last = comment;
      end = comment.end;
    }

    return last;
  }

  /// Lifts a branch one level, preserving a scope that owns declarations.
  String lift(Statement statement, int afterKeyword) {
    final leading = source.substring(afterKeyword, statement.offset).trim();
    final prefix = leading.isEmpty ? '' : '$leading$eol$indent';
    if (statement is! Block || _hasLocalDeclarations(statement)) {
      final text = source.substring(statement.offset, statement.end);
      if (statement is! Block && _hasLocalDeclarations(statement)) {
        return '$prefix{$eol$indent  $text$eol$indent}';
      }

      return '$prefix$text';
    }

    // Only shift whitespace between tokens, including comment tokens.
    final result = StringBuffer();
    int position = statement.leftBracket.end;
    void copyUntil(Token token) {
      final gap = source.substring(position, token.offset);
      result.write(gap.replaceAll('$eol$indent  ', '$eol$indent'));
      if (token != statement.rightBracket) result.write(source.substring(token.offset, token.end));
      position = token.end;
    }

    for (Token? token = statement.leftBracket.next; token != null && !token.isEof; token = token.next) {
      for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
        copyUntil(comment);
      }
      copyUntil(token);
      if (token == statement.rightBracket) break;
    }

    return '$prefix${result.toString().trim()}';
  }
}

/// Whether lifting [branch] would move local declarations into a wider scope.
bool _hasLocalDeclarations(Statement branch) =>
    branch is Block ? branch.statements.any(_declaresLocal) : _declaresLocal(branch);

bool _declaresLocal(Statement statement) => switch (statement) {
  VariableDeclarationStatement() || PatternVariableDeclarationStatement() || FunctionDeclarationStatement() => true,
  LabeledStatement(:final statement) => _declaresLocal(statement),
  _ => false,
};
