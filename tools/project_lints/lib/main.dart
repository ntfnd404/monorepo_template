import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:project_lints/project_lints.dart';

/// Entry point instance for the project analyzer plugin.
final plugin = ProjectLintsPlugin();

/// Registers custom AST lint rules and their corresponding quick fixes.
final class ProjectLintsPlugin extends Plugin {
  @override
  String get name => 'project_lints';

  @override
  void register(PluginRegistry registry) => registry
    // Rules
    ..registerLintRule(AvoidNegatedConditions())
    ..registerLintRule(AvoidUnnecessaryElse())
    ..registerLintRule(NewlineBeforeReturn())
    ..registerLintRule(PreferGuardClauses())
    ..registerWarningRule(ApiContractNaming())
    ..registerWarningRule(FeatureContractPurity())
    ..registerWarningRule(NoNavigationInBloc())
    ..registerWarningRule(NoRawEnvironmentLookup())
    // Fixes
    ..registerFixForRule(
      NewlineBeforeReturn.code,
      InsertNewlineBeforeReturn.new,
    )
    ..registerFixForRule(
      PreferGuardClauses.code,
      ConvertToGuardClause.new,
    )
    ..registerFixForRule(
      AvoidUnnecessaryElse.code,
      RemoveUnnecessaryElse.new,
    )
    ..registerFixForRule(
      AvoidNegatedConditions.code,
      InvertNegatedCondition.new,
    );
}
