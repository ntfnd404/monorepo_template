import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/source/source_range.dart';

/// The whitespace to separate, keeping trailing and leading comments attached.
SourceRange? returnGap(Statement previous, ReturnStatement current, String source) {
  if (previous.endToken.isSynthetic || current.endToken.isSynthetic) return null;
  int start = previous.end;
  SourceRange? gap;
  for (Token? comment = current.beginToken.precedingComments; comment != null; comment = comment.next) {
    final whitespace = source.substring(start, comment.offset);
    if (_blankLine.hasMatch(whitespace)) return null;
    if (whitespace.contains('\n')) {
      gap ??= SourceRange(start, whitespace.length);
    }
    start = comment.end;
  }
  if (_blankLine.hasMatch(source.substring(start, current.offset))) return null;

  return gap ?? SourceRange(start, current.offset - start);
}

final _blankLine = RegExp(r'\n[ \t]*\r?\n');
