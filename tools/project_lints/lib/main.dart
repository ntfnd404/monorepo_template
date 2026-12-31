import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:project_lints/project_lints.dart';

final plugin = ProjectLintsPlugin();

final class ProjectLintsPlugin extends Plugin {
  @override
  String get name => 'project_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(FeatureContractPurityRule());
    registry.registerWarningRule(NoNavigationInBlocRule());
    registry.registerWarningRule(NoRawEnvironmentLookupRule());
    registry.registerWarningRule(ApiContractNamingRule());
    registry.registerLintRule(NewlineBeforeReturnRule());

    registry.registerFixForRule(
      NewlineBeforeReturnRule.code,
      InsertNewlineBeforeReturnFix.new,
    );
  }
}
