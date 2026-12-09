import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:project_lints/project_lints.dart';
import 'package:project_lints/src/rules/architecture/no_navigation_in_bloc_rule.dart';

final plugin = ProjectLintsPlugin();

final class ProjectLintsPlugin extends Plugin {
  @override
  String get name => 'project_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(FeatureContractPurityRule());
    registry.registerWarningRule(NoNavigationInBlocRule());
  }
}
