import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:project_lints/src/common/branches.dart';
import 'package:project_lints/src/common/branch_text.dart';
import 'package:project_lints/src/common/conditions.dart';

/// Simplifies a negated condition and swaps branches for odd negation counts.
///
/// Both branches use braces. Existing blocks and branch comments travel
/// with their statements. A double negation keeps the original branch order.
/// A line-level `// ignore:` follows the statement into its new block.
/// The fix skips a shared line if splitting it could change suppression.
///
/// ### Example
///
/// **Before**
/// ```dart
/// if (!isReady) return 0; else return 1;
/// ```
///
/// **After**
/// ```dart
/// if (isReady) {
///   return 1;
/// } else {
///   return 0;
/// }
/// ```
class InvertNegatedCondition extends ParsedCorrectionProducer {
  /// Fix identifier used for registration and testing.
  static const _fixKind = FixKind(
    'project_lints.fix.invertNegatedCondition',
    50,
    '{0}',
  );

  /// Creates an instance of [InvertNegatedCondition].
  InvertNegatedCondition({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _fixKind;

  bool _swap = true;

  @override
  List<String> get fixArguments => [
    _swap ? 'Invert condition and swap branches' : 'Simplify condition and keep branch order',
  ];

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final ifStatement = node.thisOrAncestorOfType<IfStatement>();
    if (ifStatement == null || !canSwapIfBranches(ifStatement)) {
      return;
    }

    final condition = ifStatement.expression;
    if (!hasNegation(condition)) return;
    final source = unitResult.content;
    final positive = positiveCondition(condition, source);
    _swap = positive.swap;
    final indent = utils.getLinePrefix(ifStatement.offset);
    final eol = utils.endOfLine;
    final text = BranchText(source, unitResult.lineInfo, indent, eol);
    final thenStmt = ifStatement.thenStatement;
    final elseStmt = ifStatement.elseStatement!;
    final keyword = ifStatement.elseKeyword!;
    final start = ifStatement.rightParenthesis.end;
    final end = text.trailingEnd(elseStmt);

    final elseStart = text.elseStart(ifStatement);
    if (elseStart == null || text.lineIgnore(ifStatement.rightParenthesis) != null) return;
    final directive = source.substring(elseStart, keyword.offset).trimRight();

    String branch(Statement statement, int previousEnd) {
      final leading = source.substring(previousEnd, statement.offset);
      final body = source.substring(statement.offset, text.trailingEnd(statement));
      if (statement is Block) return '${leading.isEmpty ? ' ' : leading}$body';
      final comments = statement == elseStmt && directive.isNotEmpty ? '$directive$eol$indent  ' : leading.trimLeft();

      return ' {$eol$indent  $comments$body$eol$indent}';
    }

    final first = branch(thenStmt, start);
    final second = branch(elseStmt, keyword.end);
    final between = source.substring(text.trailingEnd(thenStmt), elseStart);
    final newThen = positive.swap ? second : first;
    final newElse = positive.swap ? first : second;
    final moved = positive.swap ? elseStmt : thenStmt;
    final last = positive.swap ? thenStmt : elseStmt;
    final separator = moved is Block && text.hasLineComment(moved) && !between.startsWith(RegExp(r'[ \t]*\r?\n'))
        ? '$eol$indent${between.trimLeft()}'
        : between;
    // A directive above the moved closing brace must not cover the next statement.
    final separate = last is Block && (text.hasLineComment(last) || text.lineIgnore(last.rightBracket) != null);
    final following = separate ? text.followingOnLine(end) : null;
    final suffix = following == null ? '' : '$eol$indent';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(SourceRange(condition.offset, condition.length), positive.text);
      builder.addSimpleReplacement(
        SourceRange(start, (following ?? end) - start),
        '$newThen${separator.isEmpty ? ' ' : separator}else$newElse$suffix',
      );
    });
  }
}
