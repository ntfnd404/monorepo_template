// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show AvoidUnnecessaryElse;
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidUnnecessaryElseTest);
  });
}

@reflectiveTest
class AvoidUnnecessaryElseTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidUnnecessaryElse();
    super.setUp();
  }

  Future<void> test_blockWithReturn_reportsElse() => assertDiagnostics(
    '''
int fn(bool flag) {
  if (flag) {
    return 1;
  } else {
    return 0;
  }
}
''',
    [lint(52, 4)],
  );

  Future<void> test_singleLineWithoutBraces_reportsElse() => assertDiagnostics(
    '''
int fn(bool flag) {
  if (flag) return 1; else return 0;
}
''',
    [lint(42, 4)],
  );

  Future<void> test_overlappingInversionUsesConditionLocation() {
    const source = 'void f(bool a) { if (!a) return; else print(1); }';

    return assertDiagnostics(source, [lint(source.indexOf('!a'), 2)]);
  }

  Future<void> test_noEarlyExit_noDiagnostics() => assertNoDiagnostics(
    '''
void fn(bool flag) {
  int x = 0;
  if (flag) {
    x = 1;
  } else {
    x = 2;
  }
}
''',
  );

  Future<void> test_ifInUnbracedOuterBranch_noDiagnostics() => assertNoDiagnostics('''
void fn(bool outer, bool inner) {
  if (outer)
    if (inner) return; else print('inner else');
}
''');
}
