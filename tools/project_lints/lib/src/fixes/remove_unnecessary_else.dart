import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:project_lints/src/common/branches.dart';
import 'package:project_lints/src/common/branch_text.dart';

/// Applies the `avoid_unnecessary_else` correction by moving the `else` body
/// after the `if`. Blocks with local declarations keep their own scope.
/// The enclosing block must contain the `if` directly. A lifted return
/// is separated from the preceding `if` by an empty line. A directive
/// immediately above `else return` moves above the lifted return. The fix
/// skips lines where a directive could also cover another statement.
///
/// ### Example
///
/// **Before**
/// ```dart
/// if (flag) return 1; else return 0;
/// ```
///
/// **After**
/// ```dart
/// if (flag) return 1;
///
/// return 0;
/// ```
class RemoveUnnecessaryElse extends ParsedCorrectionProducer {
  /// Fix identifier used for registration and testing.
  static const _fixKind = FixKind(
    'project_lints.fix.removeUnnecessaryElse',
    50,
    'Remove unnecessary else',
  );

  /// Creates an instance of [RemoveUnnecessaryElse].
  RemoveUnnecessaryElse({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _fixKind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final ifStatement = node.thisOrAncestorOfType<IfStatement>();
    if (ifStatement == null || !canRemoveElse(ifStatement)) return;
    final branch = ifStatement.elseStatement!;
    final keyword = ifStatement.elseKeyword!;
    final indent = utils.getLinePrefix(ifStatement.offset);
    final eol = utils.endOfLine;
    final text = BranchText(unitResult.content, unitResult.lineInfo, indent, eol);
    final elseStart = text.elseStart(ifStatement);
    if (elseStart == null) return;
    final startOffset = ifStatement.thenStatement.end;
    final endOffset = branch.end;
    final beforeElse = unitResult.content.substring(startOffset, elseStart).trimRight();
    final directive = unitResult.content.substring(elseStart, keyword.offset);
    final lifted = directive + text.lift(branch, keyword.end);
    final startsWithReturn =
        branch is ReturnStatement || branch is Block && branch.statements.firstOrNull is ReturnStatement;
    final separator = startsWithReturn ? '$eol$eol' : eol;
    final suffix = text.endsWithLineComment(branch) || (lifted.isEmpty && beforeElse.isNotEmpty)
        ? text.protectFollowing(endOffset)
        : '';
    final replacementBody = lifted.isEmpty ? '$beforeElse$suffix' : '$beforeElse$separator$indent$lifted$suffix';

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(
        SourceRange(startOffset, endOffset - startOffset),
        replacementBody,
      );
    });
  }
}
