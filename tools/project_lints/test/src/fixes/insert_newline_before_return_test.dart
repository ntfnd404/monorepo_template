// ignore_for_file: non_constant_identifier_names

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show NewlineBeforeReturn, InsertNewlineBeforeReturn;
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
    rule = NewlineBeforeReturn();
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

  Future<void> test_inlineMultilineLiteral() async {
    const source = 'String f() {\n  const text = """one\ntwo"""; return text;\n}\n';
    expect(await _applyFix(source), source.replaceFirst('; return', ';\n\n  return'));
  }

  Future<void> test_compactBlock() async {
    expect(await _applyFix('void f(){ print(1); return; }'), 'void f(){ print(1);\n\n  return; }');
  }

  Future<void> test_keepsCommentsAndCrLf() async {
    const source = 'int f() {\r\n  print(1); // log\r\n  // ignore: dead_code\r\n  return 1;\r\n}\r\n';
    expect(await _applyFix(source), source.replaceFirst('// log', '// log\r\n'));
  }

  Future<void> test_preservesActiveDirectiveAndFileIgnore() async {
    const source = '''
// ignore_for_file: dead_code
int f() {
  print(1);
  // ignore: unnecessary_cast
  return 42 as int;
}
''';
    expect(await _applyFix(source), source.replaceFirst('print(1);', 'print(1);\n'));
  }

  Future<void> test_ignoreTextInStringIsNotADirective() async {
    const source = "int f() {\n  print('// ignore: unnecessary_cast'); return 42;\n}";
    expect(await _applyFix(source), source.replaceFirst('; return', ';\n\n  return'));
  }

  Future<String> _applyFix(String source) async {
    testFile.writeAsStringSync(source);
    final resolvedResult = await resolveFile(testFile.path);
    final parsedLibrary = resolvedResult.session.getParsedLibrary(testFile.path) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.singleWhere((unit) => unit.path == testFile.path);

    final diagnostic = resolvedResult.diagnostics.firstWhere(
      (d) => d.diagnosticCode == NewlineBeforeReturn.code,
    );

    final context = CorrectionProducerContext.createParsed(
      libraryResult: parsedLibrary,
      unitResult: parsedUnit,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
      diagnostic: diagnostic,
    );

    final fix = InsertNewlineBeforeReturn(context: context);
    final builder = ChangeBuilder(session: resolvedResult.session);
    await fix.compute(builder);

    final edits = builder.sourceChange.edits.expand((e) => e.edits).toList();

    final fixed = SourceEdit.applySequence(source, edits);
    final fixedFile = newFile('$testPackageLibPath/fixed.dart', fixed);
    expect((await resolveFile(fixedFile.path)).diagnostics, isEmpty);

    return fixed;
  }

  Future<String> _applyFixAll(String source) async {
    testFile.writeAsStringSync(source);
    final resolvedResult = await resolveFile(testFile.path);
    final parsedLibrary = resolvedResult.session.getParsedLibrary(testFile.path) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.singleWhere((unit) => unit.path == testFile.path);

    final diagnostics = resolvedResult.diagnostics.where(
      (d) => d.diagnosticCode == NewlineBeforeReturn.code,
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

      final fix = InsertNewlineBeforeReturn(context: context);
      await fix.compute(builder);
    }

    final edits = builder.sourceChange.edits.expand((e) => e.edits).toList();

    final fixed = SourceEdit.applySequence(source, edits);
    final fixedFile = newFile('$testPackageLibPath/fixed.dart', fixed);
    expect((await resolveFile(fixedFile.path)).diagnostics, isEmpty);

    return fixed;
  }
}
