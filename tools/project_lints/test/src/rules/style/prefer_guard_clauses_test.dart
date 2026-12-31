// ignore_for_file: non_constant_identifier_names

import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:project_lints/project_lints.dart" show PreferGuardClauses;
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferGuardClausesTest);
  });
}

@reflectiveTest
class PreferGuardClausesTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferGuardClauses();
    super.setUp();
  }

  Future<void> test_triggersOnForkingBodyWithTrailingReturn() => assertDiagnostics(
    '''
bool tryMove(bool canMove) {
  if (canMove) {
    print('a');
    print('b');
    return true;
  }
  return false;
}
''',
    [lint(31, 12)],
  );

  Future<void> test_ignoresUnbracedLoopBody() =>
      assertNoDiagnostics('void f(bool a, bool b) { while (a) if (b) { print(1); print(2); return; } }');

  Future<void> test_internalLabelsDoNotExitBranch() => assertNoDiagnostics('''
void f(bool a, bool b) {
  if (a) {
    inner: while (b) { if (a) break inner; continue inner; }
  }
}
''');

  Future<void> test_ignoresNestedFunctionExit() =>
      assertNoDiagnostics('void f(bool a) { if (a) { void g() { return; } g(); } }');

  Future<void> test_ignoresSwitchCase() => assertNoDiagnostics(
    'void f(bool a) { switch(a) { case true: if (a) { print(1); print(2); return; } case false: break; } }',
  );

  Future<void> test_labeledContinueLeavingBody() {
    const source = '''
void f(bool a, bool b) {
  outer: while (a) {
    if (b) { print(1); continue outer; }
  }
}
''';

    return assertDiagnostics(source, [lint(source.indexOf('if (b)'), 6)]);
  }

  Future<void> test_ignoresIfCaseWithBinding() =>
      assertNoDiagnostics('void f(int? x) { if (x case final y?) { print(y); print(1); return; } }');

  Future<void> test_noImplicitGuardExitInFinally() => assertNoDiagnostics('''
void f(bool a, bool b) {
  try { print(a); } finally {
    if (a) { if (b) { print(1); } else { print(2); } }
  }
}
''');

  Future<void> test_ignoresSingleStatementWithoutFork() => assertNoDiagnostics('''
void check(bool isValid) {
  if (isValid) {
    print('ok');
  }
}
''');
}
