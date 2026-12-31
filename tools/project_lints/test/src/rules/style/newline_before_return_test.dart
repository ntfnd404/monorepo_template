// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart' show NewlineBeforeReturn;
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(NewlineBeforeReturnTest);
  });
}

@reflectiveTest
final class NewlineBeforeReturnTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NewlineBeforeReturn();
    super.setUp();
  }

  Future<void> test_blankInsideCommentDoesNotCount() {
    const source = 'void f() { print(1); /* comment\n\n */ return; }';

    return assertDiagnostics(source, [lint(source.indexOf('return'), 7)]);
  }

  Future<void> test_reportsWhenNoEmptyLineBeforeReturn() => assertDiagnostics(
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

  Future<void> test_reportsInsideClosureBlock() => assertDiagnostics(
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

  Future<void> test_noDiagnosticsWhenEmptyLineBeforeReturn() => assertNoDiagnostics(
    r'''
int f(int x) {
  final y = x + 1;

  return y;
}
''',
  );

  Future<void> test_noDiagnosticsWhenEmptyLineAndCommentBeforeReturn() => assertNoDiagnostics(
    r'''
int f(int x) {
  final y = x + 1;

  // Returns incremented value.
  return y;
}
''',
  );

  Future<void> test_noDiagnosticsWhenReturnIsFirstStatementInBlock() => assertNoDiagnostics(
    r'''
int f(int x) {
  return x + 1;
}
''',
  );

  Future<void> test_noDiagnosticsWhenReturnIsInBracelessIf() => assertNoDiagnostics(
    r'''
int f(int x) {
  if (x < 0) return 0;

  return x;
}
''',
  );

  Future<void> test_noDiagnosticsInPartFileWhenEmptyLineBeforeReturn() {
    newFile(
      '$testPackageLibPath/main_lib.dart',
      r'''
part 'test.dart';
''',
    );

    return assertNoDiagnostics(
      r'''
part of 'main_lib.dart';

int f(int x) {
  final y = x + 1;

  return y;
}
''',
    );
  }

  Future<void> test_reportsInPartFileWhenNoEmptyLineBeforeReturn() {
    newFile(
      '$testPackageLibPath/main_lib.dart',
      r'''
part 'test.dart';
''',
    );

    return assertDiagnostics(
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
