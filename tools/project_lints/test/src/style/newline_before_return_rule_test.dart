// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show NewlineBeforeReturnRule;
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NewlineBeforeReturnRuleTest);
  });
}

@reflectiveTest
final class NewlineBeforeReturnRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NewlineBeforeReturnRule();
    super.setUp();
  }

  Future<void> test_reportsWhenNoEmptyLineBeforeReturn() async {
    await assertDiagnostics(
      r'''
int f(int x) {
  final y = x + 1;
  return y;
}
''',
      [
        lint(36, 9),
      ],
    );
  }

  Future<void> test_reportsInsideClosureBlock() async {
    await assertDiagnostics(
      r'''
void f(List<int> items) {
  items.map((e) {
    final res = e * 2;
    return res;
  });
}
''',
      [
        lint(71, 11),
      ],
    );
  }

  Future<void> test_noDiagnosticsWhenEmptyLineBeforeReturn() async {
    await assertNoDiagnostics(
      r'''
int f(int x) {
  final y = x + 1;

  return y;
}
''',
    );
  }

  Future<void> test_noDiagnosticsWhenEmptyLineAndCommentBeforeReturn() async {
    await assertNoDiagnostics(
      r'''
int f(int x) {
  final y = x + 1;

  // Returns incremented value.
  return y;
}
''',
    );
  }

  Future<void> test_noDiagnosticsWhenReturnIsFirstStatementInBlock() async {
    await assertNoDiagnostics(
      r'''
int f(int x) {
  return x + 1;
}
''',
    );
  }

  Future<void> test_noDiagnosticsWhenReturnIsInBracelessIf() async {
    await assertNoDiagnostics(
      r'''
int f(int x) {
  if (x < 0) return 0;

  return x;
}
''',
    );
  }

  Future<void> test_noDiagnosticsInPartFileWhenEmptyLineBeforeReturn() async {
    newFile(
      '$testPackageLibPath/main_lib.dart',
      r'''
part 'test.dart';
''',
    );

    await assertNoDiagnostics(
      r'''
part of 'main_lib.dart';

int f(int x) {
  final y = x + 1;

  return y;
}
''',
    );
  }

  Future<void> test_reportsInPartFileWhenNoEmptyLineBeforeReturn() async {
    newFile(
      '$testPackageLibPath/main_lib.dart',
      r'''
part 'test.dart';
''',
    );

    await assertDiagnostics(
      r'''
part of 'main_lib.dart';

int f(int x) {
  final y = x + 1;
  return y;
}
''',
      [
        lint(62, 9),
      ],
    );
  }
}
