import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Restricts compile-time environment reads to application environment loaders.
final class NoRawEnvironmentLookupRule extends AnalysisRule {
  static const code = LintCode(
    'no_raw_environment_lookup',
    'Read compile-time environment values only from an app environment loader.',
  );

  NoRawEnvironmentLookupRule()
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
    if (!path.contains('/lib/')) return;
    final isApprovedLoader = RegExp(
      r'/apps/[^/]+/lib/src/environment/[^/]+_environment_source\.dart$',
    ).hasMatch(path);
    if (isApprovedLoader) return;

    registry.addMethodInvocation(this, _EnvironmentLookupVisitor(this));
    registry.addInstanceCreationExpression(
      this,
      _EnvironmentLookupVisitor(this),
    );
  }
}

final class _EnvironmentLookupVisitor extends SimpleAstVisitor<void> {
  const _EnvironmentLookupVisitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    final typeName = switch (target) {
      SimpleIdentifier() => target.name,
      _ => null,
    };
    if (node.methodName.name == 'fromEnvironment' &&
        (typeName == 'String' || typeName == 'bool' || typeName == 'int')) {
      rule.reportAtNode(node);
    }
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (RegExp(
      r'^(const\s+)?(String|bool|int)\.fromEnvironment\(',
    ).hasMatch(node.toSource())) {
      rule.reportAtNode(node);
    }
  }
}
