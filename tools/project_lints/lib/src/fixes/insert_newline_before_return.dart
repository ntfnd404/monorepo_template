import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';
import 'package:project_lints/src/common/branch_text.dart';
import 'package:project_lints/src/common/return_gap.dart';
import 'package:project_lints/src/rules/style/newline_before_return.dart';

/// Separates a return from the preceding statement in the same block.
///
/// Only whitespace between tokens changes, including for inline returns.
/// The fix supports Fix All in File and preserves the file's line endings.
/// Both modes skip inline returns that share a suppressed line with other
/// code. A standalone `// ignore:` stays immediately above the return.
///
/// ### Example with an inline return
///
/// **Before**
///
/// ```dart
/// const text = """one
/// two"""; return text;
/// ```
///
/// **After**
///
/// ```dart
/// const text = """one
/// two""";
///
/// return text;
/// ```
///
/// ### Example with a separate return
///
/// **Before**
///
/// ```dart
///   final result = value + 1;
///   return result;
/// ```
///
/// **After**
///
/// ```dart
///   final result = value + 1;
///
///   return result;
/// ```
final class InsertNewlineBeforeReturn extends ParsedCorrectionProducer {
  static const _fixKind = FixKind(
    'project_lints.fix.insertNewlineBeforeReturn',
    DartFixKindPriority.standard,
    'Insert a blank line before return',
  );

  /// Creates the fix for the selected return statement.
  InsertNewlineBeforeReturn({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.acrossSingleFile;

  @override
  FixKind get fixKind => _fixKind;

  bool _edited = false;

  // The server can pass other rules' diagnostics to a file-wide producer.
  // A null kind also keeps those diagnostics out of the server's edit count.
  @override
  FixKind? get multiFixKind => _edited
      ? const FixKind(
          'project_lints.fix.insertNewlineBeforeReturn.multi',
          DartFixKindPriority.standard,
          'Insert blank lines before returns in file',
        )
      : null;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    if (diagnostic?.diagnosticCode != NewlineBeforeReturn.code) return;
    final target = node;
    if (target is! ReturnStatement || target.parent is! Block) return;
    final block = target.parent as Block;
    final index = block.statements.indexOf(target);
    if (index < 1) return;
    final previous = block.statements[index - 1];
    final gap = returnGap(previous, target, unitResult.content);
    if (gap == null) return;

    final eol = utils.endOfLine;
    final whitespace = utils.getText(gap.offset, gap.length);
    final indent = utils.getLinePrefix(previous.offset);
    final text = BranchText(unitResult.content, unitResult.lineInfo, indent, eol);
    if (text.splitsIgnore(previous.end, target.beginToken)) return;
    final inlineBlock =
        unitResult.lineInfo.getLocation(block.offset).lineNumber ==
        unitResult.lineInfo.getLocation(previous.offset).lineNumber;
    final replacement = whitespace.contains('\n') ? '$eol$whitespace' : '$eol$eol$indent${inlineBlock ? '  ' : ''}';
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(gap, replacement);
    });
    _edited = true;
  }
}
