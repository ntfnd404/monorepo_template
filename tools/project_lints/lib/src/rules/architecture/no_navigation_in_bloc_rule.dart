import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Prohibits importing navigation contracts or `package:navigation` inside
/// BLoC and Cubit files. Navigation must be triggered from the UI layer.
final class NoNavigationInBlocRule extends AnalysisRule {
  static const code = LintCode(
    'no_navigation_in_bloc',
    'Do not use navigators or routing packages inside BLoC/Cubit. Emit a state and handle navigation in the UI layer via BlocListener.',
  );

  NoNavigationInBlocRule()
    : super(
        name: code.lowerCaseName,
        description: code.problemMessage,
      );

  @override
  bool get canUseParsedResult => true;

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    final isBlocFile =
        path.endsWith('_bloc.dart') ||
        path.endsWith('_cubit.dart') ||
        path.contains(
          '/application/bloc/',
        );

    if (!isBlocFile) return;

    registry.addImportDirective(this, _BlocNavigationImportVisitor(this));
    registry.addNamedType(this, _BlocNavigatorTypeVisitor(this));
  }
}

final class _BlocNavigationImportVisitor extends SimpleAstVisitor<void> {
  const _BlocNavigationImportVisitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue ?? '';
    if (uri.startsWith('package:navigation/') ||
        uri.endsWith('_navigator.dart') ||
        uri.endsWith('_external_navigator.dart') ||
        uri.endsWith('_routes.dart')) {
      rule.reportAtNode(node);
    }
  }
}

final class _BlocNavigatorTypeVisitor extends SimpleAstVisitor<void> {
  const _BlocNavigatorTypeVisitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitNamedType(NamedType node) {
    final typeName = node.name.lexeme;
    if (typeName.endsWith('Navigator') || typeName == 'RouterDriver') {
      rule.reportAtNode(node);
    }
  }
}
