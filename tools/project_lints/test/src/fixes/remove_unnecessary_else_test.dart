// ignore_for_file: non_constant_identifier_names

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show AvoidUnnecessaryElse, RemoveUnnecessaryElse;
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(RemoveUnnecessaryElseFixTest);
  });
}

@reflectiveTest
final class RemoveUnnecessaryElseFixTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidUnnecessaryElse();
    super.setUp();
  }

  Future<void> test_removesBlockElseAfterReturn() async {
    const source = '''
int fn(bool flag) {
  if (flag) {
    return 1;
  } else {
    return 0;
  }
}
''';
    const expected = '''
int fn(bool flag) {
  if (flag) {
    return 1;
  }

  return 0;
}
''';

    final fixed = await _applyFix(source);

    expect(fixed, expected);
  }

  Future<void> test_removesSingleLineElseAfterReturn() async {
    const source = '''
int fn(bool flag) {
  if (flag) return 1; else return 0;
}
''';
    const expected = '''
int fn(bool flag) {
  if (flag) return 1;

  return 0;
}
''';

    final fixed = await _applyFix(source);

    expect(fixed, expected);
  }

  Future<void> test_keepsScopeOfShadowingDeclaration() async {
    const source = '''
void fn(bool flag) {
  const count = 0;
  print(count);
  if (flag) return; else {
    const count = 1;
    print(count);
  }
}
''';
    const expected = '''
void fn(bool flag) {
  const count = 0;
  print(count);
  if (flag) return;
  {
    const count = 1;
    print(count);
  }
}
''';

    final fixed = await _applyFix(source);
    expect(fixed, expected);
    final fixedFile = newFile('$testPackageLibPath/fixed.dart', fixed);
    expect((await resolveFile(fixedFile.path)).diagnostics, isEmpty);
  }

  Future<void> test_keepsCommentsAndEmptyLines() async {
    const source = '''
void f(bool a) {
  if (a) return; // early
  else /* fallback */ {
    // ignore: dead_code
    print(1); // first

    print(2);
    // end
  }
}
''';
    expect(await _applyFix(source), '''
void f(bool a) {
  if (a) return; // early
  /* fallback */
  // ignore: dead_code
  print(1); // first

  print(2);
  // end
}
''');
  }

  Future<void> test_preservesPatternAndFunctionScope() async {
    const source = '''
void f(bool a) {
  int value() => 3;
  print(value());
  if (a) return; else {
    final (x, y) = (1, 2);
    int value() => x+y;
    print(value());
  }
}
''';
    expect(await _applyFix(source), source.replaceFirst(' else ', '\n  '));
  }

  Future<void> test_keepsFollowingStatementAfterLineComment() async {
    const source = 'void f(bool a) {\n  if (a) return; else { print(1); // why\n  } print(2);\n}';
    final fixed = await _applyFix(source);
    expect(fixed, matches(r'print\(1\); // why\n +print\(2\);'));
  }

  Future<void> test_preservesInterpolatedStringAndBlockComment() async {
    const source = r'''
void f(bool a) {
  if (a) return; else {
    /* first
    second */
    print("""one $a
    two ${a.toString()}""");
  }
}
''';
    final fixed = await _applyFix(source);
    expect(fixed, contains('/* first\n    second */'));
    expect(fixed, contains(source.substring(source.indexOf('"""'), source.lastIndexOf('"""') + 3)));
  }

  Future<void> test_movesActiveIgnoreWithElseReturn() async {
    const source = '''
int f(bool ready) {
  if (ready) return 1;
  // ignore: unnecessary_cast, dead_code
  else return 42 as int;
}
''';
    final control = newFile('$testPackageLibPath/control.dart', source.replaceFirst('ignore:', 'control:'));
    expect(
      (await resolveFile(control.path)).diagnostics.map((d) => d.diagnosticCode.lowerCaseName),
      contains('unnecessary_cast'),
    );
    expect(await _applyFix(source), '''
int f(bool ready) {
  if (ready) return 1;

  // ignore: unnecessary_cast, dead_code
  return 42 as int;
}
''');
  }

  Future<String> _applyFix(String source) async {
    testFile.writeAsStringSync(source);
    final resolvedResult = await resolveFile(testFile.path);
    final parsedLibrary = resolvedResult.session.getParsedLibrary(testFile.path) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.singleWhere((unit) => unit.path == testFile.path);

    final diagnostic = resolvedResult.diagnostics.firstWhere(
      (d) => d.diagnosticCode == AvoidUnnecessaryElse.code,
    );

    final context = CorrectionProducerContext.createParsed(
      libraryResult: parsedLibrary,
      unitResult: parsedUnit,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
      diagnostic: diagnostic,
    );

    final fix = RemoveUnnecessaryElse(context: context);
    final builder = ChangeBuilder(session: resolvedResult.session);
    await fix.compute(builder);

    final edits = builder.sourceChange.edits.expand((e) => e.edits).toList();

    final fixed = SourceEdit.applySequence(source, edits);
    final checked = newFile('$testPackageLibPath/checked.dart', fixed);
    expect((await resolveFile(checked.path)).diagnostics, isEmpty);

    return fixed;
  }
}
