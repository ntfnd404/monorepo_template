import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

final class InsertNewlineBeforeReturnFix extends ResolvedCorrectionProducer {
  static const fixKindValue = FixKind(
    'project_lints.fix.insertNewlineBeforeReturn',
    DartFixKindPriority.standard,
    'Insert a blank line before return',
  );

  InsertNewlineBeforeReturnFix({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.acrossSingleFile;

  @override
  FixKind get fixKind => fixKindValue;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final targetNode = node;
    if (targetNode is! ReturnStatement) return;

    final lineNumber = unitResult.lineInfo.getLocation(targetNode.offset).lineNumber;
    final lineStart = unitResult.lineInfo.getOffsetOfLine(lineNumber - 1);

    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(lineStart, utils.endOfLine);
    });
  }
}
