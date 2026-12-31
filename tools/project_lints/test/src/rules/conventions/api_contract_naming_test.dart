// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:project_lints/project_lints.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ApiContractNamingTest);
  });
}

@reflectiveTest
final class ApiContractNamingTest extends AnalysisRuleTest {
  @override
  String get testFileName => 'src/chat.dart';

  @override
  void setUp() {
    rule = ApiContractNaming();
    super.setUp();
  }

  @override
  String get testPackageRootPath => '$workspaceRootPath/features/chat/chat_api';

  Future<void> test_reportsInvalidPublicNames() {
    const source = 'abstract class ChatFacade {} abstract interface class ChatService {}';

    return assertDiagnostics(source, [lint(source.indexOf('ChatFacade'), 10), lint(source.indexOf('ChatService'), 11)]);
  }

  Future<void> test_allowsContractsAndModels() => assertNoDiagnostics('''
abstract interface class ChatGateway {}
abstract interface class ChatExternalNavigator {}
class ChatModel {}
abstract class _Helper {}
class Helper implements _Helper {}
''');

  Future<void> test_otherPackagesAreExempt() async {
    final path = '$workspaceRootPath/packages/core/storage_api/lib/src/storage.dart';
    newFile(path, 'abstract class LogStorage {} abstract class KeyValueStore {}');
    newAnalysisOptionsYamlFile(
      '$workspaceRootPath/packages/core/storage_api',
      'linter:\n  rules:\n    - ${rule.name}\n',
    );
    final unit = await resolveFile(path);
    assertDiagnosticsIn(unit.diagnostics, []);
  }
}
