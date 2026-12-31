// ignore_for_file: non_constant_identifier_names

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show NewlineBeforeReturnRule, InsertNewlineBeforeReturnFix;
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(InsertNewlineBeforeReturnFixTest);
  });
}

@reflectiveTest
final class InsertNewlineBeforeReturnFixTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NewlineBeforeReturnRule();
    super.setUp();
  }

  Future<void> test_insertsBlankLineBeforeReturn() async {
    const source = '''
int f(int x) {
  final y = x + 1;
  return y;
}
''';
    const expected = '''
int f(int x) {
  final y = x + 1;

  return y;
}
''';

    final fixed = await _applyFix(source);

    expect(fixed, expected);
  }

  Future<void> test_preservesIndentationForNestedBlocks() async {
    const source = '''
int f(int x) {
  if (x > 0) {
    final y = x + 1;
    return y;
  }

  return 0;
}
''';
    const expected = '''
int f(int x) {
  if (x > 0) {
    final y = x + 1;

    return y;
  }

  return 0;
}
''';

    final fixed = await _applyFix(source);

    expect(fixed, expected);
  }

  Future<void> test_fixesMultipleViolationsInSingleFile() async {
    const source = '''
int f(int x) {
  if (x > 0) {
    final y = x + 1;
    return y;
  }
  final z = x - 1;
  return z;
}
''';
    const expected = '''
int f(int x) {
  if (x > 0) {
    final y = x + 1;

    return y;
  }
  final z = x - 1;

  return z;
}
''';

    final fixed = await _applyFixAll(source);

    expect(fixed, expected);
  }

  Future<String> _applyFix(String source) async {
    testFile.writeAsStringSync(source);
    final resolvedResult = await resolveFile(testFile.path);
    final parsedLibrary = resolvedResult.session.getParsedLibrary(testFile.path) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.first;

    final diagnostic = resolvedResult.diagnostics.firstWhere(
      (d) => d.diagnosticCode == NewlineBeforeReturnRule.code,
    );

    final context = CorrectionProducerContext.createParsed(
      libraryResult: parsedLibrary,
      unitResult: parsedUnit,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
      diagnostic: diagnostic,
    );

    final fix = InsertNewlineBeforeReturnFix(context: context);
    final builder = ChangeBuilder(session: resolvedResult.session);
    await fix.compute(builder);

    final edits = builder.sourceChange.edits.expand((e) => e.edits).toList();

    return SourceEdit.applySequence(source, edits);
  }

  Future<String> _applyFixAll(String source) async {
    testFile.writeAsStringSync(source);
    final resolvedResult = await resolveFile(testFile.path);
    final parsedLibrary = resolvedResult.session.getParsedLibrary(testFile.path) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.first;

    final diagnostics = resolvedResult.diagnostics.where(
      (d) => d.diagnosticCode == NewlineBeforeReturnRule.code,
    );

    final builder = ChangeBuilder(session: parsedUnit.session);
    for (final diagnostic in diagnostics) {
      final context = CorrectionProducerContext.createParsed(
        libraryResult: parsedLibrary,
        unitResult: parsedUnit,
        selectionOffset: diagnostic.offset,
        selectionLength: diagnostic.length,
        diagnostic: diagnostic,
      );

      final fix = InsertNewlineBeforeReturnFix(context: context);
      await fix.compute(builder);
    }

    final edits = builder.sourceChange.edits.expand((e) => e.edits).toList();

    return SourceEdit.applySequence(source, edits);
  }
}
