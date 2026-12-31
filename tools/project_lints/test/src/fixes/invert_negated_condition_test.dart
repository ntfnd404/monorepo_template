// ignore_for_file: non_constant_identifier_names

import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show AvoidNegatedConditions, InvertNegatedCondition;
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(InvertNegatedConditionFixTest);
  });
}

@reflectiveTest
final class InvertNegatedConditionFixTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidNegatedConditions();
    super.setUp();
  }

  Future<void> test_invertsBangConditionInBlockIfElse() {
    const source = '''
int fn(bool isReady) {
  if (!isReady) {
    return 0;
  } else {
    return 1;
  }
}
''';
    const expected = '''
int fn(bool isReady) {
  if (isReady) {
    return 1;
  } else {
    return 0;
  }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_addsBracesWithoutSdkLint() {
    const source = '''
int fn(int? a) {
  if (a != null) return a; else return 0;
}
''';
    const expected = '''
int fn(int? a) {
  if (a == null) {
    return 0;
  } else {
    return a;
  }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_keepsBlockAroundNestedIf() {
    const source = '''
void fn(bool a, bool b) {
  if (!a) print(1); else { if (b) print(2); }
}
''';
    const expected = '''
void fn(bool a, bool b) {
  if (a) { if (b) print(2); } else {
    print(1);
  }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_separatesTokensInCompactInput() {
    const source = '''
void fn(int? a) {
  if (a!!=0)print(1); else print(2);
}
''';
    const expected = '''
void fn(int? a) {
  if (a! == 0) {
    print(2);
  } else {
    print(1);
  }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_wrapsLoopWhoseBodyCouldAbsorbElse() {
    const source = '''
void fn(bool a, bool b) {
  if (!a) print(1); else for (int i = 0; i < 1; i++) if (b) print(2);
}
''';
    const expected = '''
void fn(bool a, bool b) {
  if (a) {
    for (int i = 0; i < 1; i++) if (b) print(2);
  } else {
    print(1);
  }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_preservesCommentsAroundNegationAndInsideBranches() {
    const source = '''
void fn(bool a) {
  if (!/* explain a */ (/* before */ a /* after */)) /* fallback */ { /* why 1 */ print(1); }
  /* between branches */ else /* success */ { print(2); }
}
''';
    const expected = '''
void fn(bool a) {
  if (/* explain a */ /* before */ a /* after */) /* success */ { print(2); }
  /* between branches */ else /* fallback */ { /* why 1 */ print(1); }
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_movesInlineCommentWithoutSwallowingFollowingStatement() {
    const source = '''
void fn(int a) {
  if (a /* left */ != /* right */ 0) print(1); // nonzero
  else print(2); print(3);
}
''';
    const expected = '''
void fn(int a) {
  if (a /* left */ == /* right */ 0) {
    print(2);
  }
  else {
    print(1); // nonzero
  } print(3);
}
''';

    return _assertFix(source, expected);
  }

  Future<void> test_evenNegationsKeepBranchOrder() => _assertFix(
    'void f(bool a) { if ((!!a)) { print(1); } else { print(2); } }',
    'void f(bool a) { if (a) { print(1); } else { print(2); } }',
  );

  Future<void> test_negatedInequality() => _assertFix(
    'void f(int a) { if (!(a != 1)) { print(1); } else { print(2); } }',
    'void f(int a) { if (a == 1) { print(1); } else { print(2); } }',
  );

  Future<void> test_trailingCommentsOnBothBranches() => _assertFix(
    '''
void f(bool a) {
  if ((!a)) { print(1); } // no
  else { print(2); } // yes
}
''',
    '''
void f(bool a) {
  if (a) { print(2); } // yes
  else { print(1); } // no
}
''',
  );

  Future<void> test_preservesDirectiveInsideMultilineCondition() => _assertFix(
    '''
int f(bool ready) {
  if (!
      // ignore: unnecessary_cast
      (ready as bool)
  ) return 0; else return 1;
}
''',
    '''
int f(bool ready) {
  if (
      // ignore: unnecessary_cast
      ready as bool
  ) {
    return 1;
  } else {
    return 0;
  }
}
''',
  );

  Future<void> test_movesActiveIgnoreInsideSwappedBlock() => _assertFix(
    '''
int f(bool ready) {
  if (!ready) return 1;
  // ignore: unnecessary_cast
  else return 42 as int;
}
''',
    '''
int f(bool ready) {
  if (ready) {
    // ignore: unnecessary_cast
    return 42 as int;
  }
  else {
    return 1;
  }
}
''',
  );

  Future<void> test_keepsFollowingCastOutsideMovedIgnore() => _assertFix(
    '''
void f(bool a) {
  if (!a) {
    // ignore: unnecessary_cast
    print(1 as int); }
  else { print(0); } print(2 as int);
}
''',
    '''
void f(bool a) {
  if (a) { print(0); }
  else {
    // ignore: unnecessary_cast
    print(1 as int); }
  print(2 as int);
}
''',
    remainingCast: '2 as int',
  );

  Future<void> _assertFix(String source, String expected, {String? remainingCast}) async {
    final original = newFile(testFile.path, source);
    final resolvedResult = await resolveFile(original.path);
    final diagnostics = resolvedResult.diagnostics.where(
      (diagnostic) => diagnostic.diagnosticCode == AvoidNegatedConditions.code,
    );
    expect(
      diagnostics,
      hasLength(1),
      reason: 'Actual diagnostics: ${resolvedResult.diagnostics}',
    );
    final diagnostic = diagnostics.single;

    final parsedLibrary = resolvedResult.session.getParsedLibrary(
      testFile.path,
    ) as ParsedLibraryResult;
    final parsedUnit = parsedLibrary.units.singleWhere(
      (unit) => unit.path == resolvedResult.path,
    );

    final context = CorrectionProducerContext.createParsed(
      libraryResult: parsedLibrary,
      unitResult: parsedUnit,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
      diagnostic: diagnostic,
    );

    final fix = InvertNegatedCondition(context: context);
    final builder = ChangeBuilder(session: resolvedResult.session);
    await fix.compute(builder);

    final fileEdits = builder.sourceChange.edits;
    expect(fileEdits, hasLength(1));
    expect(fileEdits.single.file, resolvedResult.path);
    final fixed = SourceEdit.applySequence(
      original.readAsStringSync(),
      fileEdits.single.edits,
    );
    expect(fixed, normalizeSource(expected));

    final fixedFile = newFile('$testPackageLibPath/fixed.dart', fixed);
    final fixedResult = await resolveFile(fixedFile.path);
    if (remainingCast != null) {
      final warning = fixedResult.diagnostics.single;
      expect(warning.diagnosticCode.lowerCaseName, 'unnecessary_cast');
      expect(warning.offset, fixed.indexOf(remainingCast));

      return;
    }
    expect(
      fixedResult.diagnostics,
      isEmpty,
      reason: 'Corrected source:\n$fixed',
    );
  }
}
