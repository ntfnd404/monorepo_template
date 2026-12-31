import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:project_lints/src/common/guard_clauses.dart';
import 'package:project_lints/src/common/branch_text.dart';
import 'package:project_lints/src/common/conditions.dart';

/// Applies `prefer_guard_clauses` to an `if` in a block.
///
/// The fix inverts the condition, emits an early exit, and moves the original
/// body after the guard. It reuses a following exit statement when present.
/// At the end of a block it uses `continue;` in a loop or `return;` in a
/// function. It uses the file's formatter page width to choose between a
/// single-line guard and a block. Blocks with local declarations keep their
/// own scope. An exit with leading comments or a line-level `// ignore:`
/// keeps a block so the directive stays on the exit.
///
/// ### Example
///
/// **Before**
///
/// ```dart
/// bool tryMove(bool canMove) {
///   if (canMove) {
///     move();
///     notify();
///     return true;
///   }
///   return false;
/// }
/// ```
///
/// **After**
///
/// ```dart
/// bool tryMove(bool canMove) {
///   if (!canMove) return false;
///
///   move();
///   notify();
///   return true;
/// }
/// ```
class ConvertToGuardClause extends ResolvedCorrectionProducer {
  static const _fixKind = FixKind(
    "project_lints.fix.convertToGuardClause",
    50,
    "Convert to guard clause",
  );

  /// Creates the fix for the selected guard clause diagnostic.
  ConvertToGuardClause({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _fixKind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final ifStatement = node.thisOrAncestorOfType<IfStatement>();
    if (ifStatement == null) return;

    final exit = guardExitFor(ifStatement);
    if (exit == null) return;
    final source = unitResult.content;
    final indent = utils.getLinePrefix(ifStatement.offset);
    final eol = utils.endOfLine;
    final text = BranchText(source, unitResult.lineInfo, indent, eol);
    final condition = ifStatement.expression;
    final header =
        source.substring(ifStatement.offset, condition.offset) +
        invertedGuard(condition, source) +
        source.substring(condition.end, ifStatement.rightParenthesis.end);
    final next = exit.next;
    if (text.lineIgnore(ifStatement.rightParenthesis) != null ||
        text.hasIgnoredBrace(ifStatement.thenStatement) ||
        next != null && text.splitsIgnore(ifStatement.end, next.beginToken)) {
      return;
    }
    final bodyEnd = text.trailingEnd(ifStatement);
    final trailingBody = source.substring(ifStatement.end, bodyEnd);
    final endOffset = next == null ? bodyEnd : text.trailingEnd(next);
    final leadingExit = next == null ? '' : source.substring(bodyEnd, next.offset).trim();
    final guardExit = next == null ? exit.guard : source.substring(next.offset, endOffset);
    final singleLine = '$header $guardExit';
    final options = unitResult.session.analysisContext.getAnalysisOptionsForFile(unitResult.file);
    final width = options.formatterOptions.pageWidth ?? 80;
    final fits =
        (next == null || text.lineIgnore(next.beginToken) == null) &&
        leadingExit.isEmpty &&
        !singleLine.contains('\n') &&
        indent.length + singleLine.length <= width;
    final prefix = leadingExit.isEmpty ? '' : '$leadingExit$eol$indent  ';
    final guard = fits ? singleLine : '$header {$eol$indent  $prefix$guardExit$eol$indent}';
    final body = text.lift(ifStatement.thenStatement, ifStatement.rightParenthesis.end);
    final endsInComment = text.endsWithLineComment(ifStatement.thenStatement);
    final between = endsInComment && trailingBody.isNotEmpty ? '$eol$indent' : '';
    final suffix = text.hasLineComment(ifStatement) || endsInComment ? text.protectFollowing(endOffset) : '';
    final replacement = '$guard$eol$eol$indent$body$between$trailingBody$suffix';

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        SourceRange(ifStatement.offset, endOffset - ifStatement.offset),
        replacement,
      );
    });
  }
}
