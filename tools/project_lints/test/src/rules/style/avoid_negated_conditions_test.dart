// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show AvoidNegatedConditions;
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidNegatedConditionsTest);
  });
}

@reflectiveTest
class AvoidNegatedConditionsTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidNegatedConditions();
    super.setUp();
  }

  Future<void> test_bangOperatorWithElse_reportsCondition() => assertDiagnostics(
    '''
int fn(bool isReady) {
  if (!isReady) {
    return 0;
  } else {
    return 1;
  }
}
''',
    [lint(29, 8)],
  );

  Future<void> test_notEqualsSingleLine_reportsCondition() => assertDiagnostics(
    '''
int fn(int? a) {
  if (a != null) return a; else return 0;
}
''',
    [lint(23, 9)],
  );

  Future<void> test_reportsParenthesizedNegation() {
    const source = 'void f(bool a) { if ((!a)) print(1); else print(2); }';

    return assertDiagnostics(source, [lint(source.indexOf('(!a)'), 4)]);
  }

  Future<void> test_guardClauseWithoutElse_noDiagnostics() => assertNoDiagnostics(
    '''
void fn(bool isReady) {
  if (!isReady) return;
  print('Ready');
}
''',
  );

  Future<void> test_positiveConditionWithElse_noDiagnostics() => assertNoDiagnostics('''
int fn(bool isReady) {
  if (isReady) return 1; else return 0;
}
''');

  Future<void> test_ifCaseWithNegatedExpression_noDiagnostics() => assertNoDiagnostics('''
int fn(bool isReady) {
  if (!isReady case false) return 1; else return 0;
}
''');

  Future<void> test_elseIfChain_noDiagnostics() => assertNoDiagnostics('''
int fn(bool a, bool b, bool c) {
  if (!a) {
    return 0;
  } else if (!b) {
    return 1;
  } else if (!c) {
    return 2;
  } else {
    return 3;
  }
}
''');
}
