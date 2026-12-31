// ignore_for_file: non_constant_identifier_names

import "package:analysis_server_plugin/edit/dart/correction_producer.dart";
import "package:analyzer/dart/analysis/results.dart";
import "package:analyzer_testing/analysis_rule/analysis_rule.dart";
import "package:analyzer_plugin/utilities/change_builder/change_builder_core.dart";
import "package:project_lints/project_lints.dart" show ConvertToGuardClause, PreferGuardClauses;
import "package:test/test.dart";
import "package:test_reflective_loader/test_reflective_loader.dart";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ConvertToGuardClauseTest);
  });
}

@reflectiveTest
class ConvertToGuardClauseTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferGuardClauses();
    super.setUp();
  }

  Future<void> test_singleLineGuardWithoutBraces() {
    const original = '''
bool tryMove(bool canMove) {
  if (canMove) {
    print('a');
    print('b');
    return true;
  }
  return false;
}
''';

    const expected = '''
bool tryMove(bool canMove) {
  if (!canMove) return false;

  print('a');
  print('b');
  return true;
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_longGuardUsesBraces() {
    const original = '''
bool tryMove(bool canMoveRightNowWithoutAnyObstaclesOnTheCurrentGameBoardPosition) {
  if (canMoveRightNowWithoutAnyObstaclesOnTheCurrentGameBoardPosition) {
    print('a');
    print('b');
    return true;
  }
  return false;
}
''';

    const expected = '''
bool tryMove(bool canMoveRightNowWithoutAnyObstaclesOnTheCurrentGameBoardPosition) {
  if (!canMoveRightNowWithoutAnyObstaclesOnTheCurrentGameBoardPosition) {
    return false;
  }

  print('a');
  print('b');
  return true;
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_voidFunctionUsesBareReturn() {
    const original = '''
void save(bool isDirty, bool isNew) {
  if (isDirty) {
    if (isNew) {
      print('insert');
    } else {
      print('update');
    }
    print('notify');
  }
}
''';

    const expected = '''
void save(bool isDirty, bool isNew) {
  if (!isDirty) return;

  if (isNew) {
    print('insert');
  } else {
    print('update');
  }
  print('notify');
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_keepsScopeOfShadowingDeclaration() {
    const original = '''
void fn(bool a, bool b) {
  const count = 0;
  print(count);
  if (a) {
    const count = 1;
    if (b) { print(count); } else { print(2); }
  }
}
''';
    const expected = '''
void fn(bool a, bool b) {
  const count = 0;
  print(count);
  if (!a) return;

  {
    const count = 1;
    if (b) { print(count); } else { print(2); }
  }
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_preservesMultilineStringInLiftedStatement() {
    const original = '''
bool fn(bool a) {
  if (a) {
    print("""first
    second""");
    print(2);
    return true;
  }
  return false;
}
''';
    const expected = '''
bool fn(bool a) {
  if (!a) return false;

  print("""first
    second""");
  print(2);
  return true;
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_preservesCommentsAndCrLf() {
    const original = '''
bool f(int x) {
  if (x /* keep */ == 1) {
    // ignore: dead_code
    print(x); // yes

    print(2);
    return true;
  }
  // fallback
  return false; // no
}
''';
    const expected = '''
bool f(int x) {
  if (x /* keep */ != 1) {
    // fallback
    return false; // no
  }

  // ignore: dead_code
  print(x); // yes

  print(2);
  return true;
}
''';

    return _assertFix(original.replaceAll('\n', '\r\n'), expected.replaceAll('\n', '\r\n'));
  }

  Future<void> test_loopExitInsideTry() {
    const original = '''
void f(bool a, bool b) {
  while (a) {
    try {
      if (b) {
        print(1);
        print(2);
        break;
      }
    } finally {
      print(3);
    }
  }
}
''';
    const expected = '''
void f(bool a, bool b) {
  while (a) {
    try {
      if (!b) continue;

      print(1);
      print(2);
      break;
    } finally {
      print(3);
    }
  }
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_lineCommentOnBodyDoesNotHideClosingBrace() {
    const source = 'bool f(bool a) { if (a) { print(1); print(2); return true; } // yes\n  return false;}';
    const expected = 'bool f(bool a) { if (!a) return false;\n\nprint(1); print(2); return true; // yes\n}';

    return _assertFix(source, expected);
  }

  Future<void> test_catchUsesReturn() {
    const original = '''
void f(bool a, bool b) {
  try { print(a); } catch (_) {
    if (a) {
      if (b) { print(1); } else { print(2); }
    }
  }
}
''';
    const expected = '''
void f(bool a, bool b) {
  try { print(a); } catch (_) {
    if (!a) return;

    if (b) { print(1); } else { print(2); }
  }
}
''';

    return _assertFix(original, expected);
  }

  Future<void> test_keepsActiveIgnoreOnExit() => _assertFix(
    '''
int f(bool ready) {
  if (ready) {
    print(1);
    print(2);
    return 1;
  }
  // ignore: unnecessary_cast
  return 42 as int;
}
''',
    '''
int f(bool ready) {
  if (!ready) {
    // ignore: unnecessary_cast
    return 42 as int;
  }

  print(1);
  print(2);
  return 1;
}
''',
  );

  Future<void> test_keepsTrailingIgnoreOnExit() => _assertFix(
    '''
int f(bool ready) {
  if (ready) { print(1); print(2); return 1; }
  return 42 as int; // ignore: unnecessary_cast
}
''',
    '''
int f(bool ready) {
  if (!ready) {
    return 42 as int; // ignore: unnecessary_cast
  }

  print(1); print(2); return 1;
}
''',
  );

  Future<void> _assertFix(String original, String expected) async {
    testFile.writeAsStringSync(original);
    final filePath = convertPath("$testPackageLibPath/$testFileName");
    final unitResult = await resolveFile(filePath);

    final diagnostic = unitResult.diagnostics.firstWhere(
      (d) => d.diagnosticCode.lowerCaseName == rule.name,
    );

    final libraryResult = await unitResult.session.getResolvedLibrary(unitResult.path) as ResolvedLibraryResult;

    final context = CorrectionProducerContext.createResolved(
      libraryResult: libraryResult,
      unitResult: unitResult,
      selectionOffset: diagnostic.offset,
      selectionLength: diagnostic.length,
    );

    final producer = ConvertToGuardClause(context: context);
    final builder = ChangeBuilder(session: unitResult.session);
    await producer.compute(builder);

    String fixedContent = original;
    for (final fileEdit in builder.sourceChange.edits) {
      final edits = fileEdit.edits.toList()..sort((a, b) => b.offset.compareTo(a.offset));
      for (final edit in edits) {
        fixedContent = fixedContent.replaceRange(
          edit.offset,
          edit.offset + edit.length,
          edit.replacement,
        );
      }
    }

    expect(fixedContent, expected);
    final fixedFile = newFile("$testPackageLibPath/fixed.dart", fixedContent);
    expect((await resolveFile(fixedFile.path)).diagnostics, isEmpty);
  }
}
