import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Enforces standardized naming inside `*_api` packages:
/// Use `*Gateway` for business contracts and `*ExternalNavigator` for outbound routing contracts.
final class ApiContractNamingRule extends AnalysisRule {
  static const code = LintCode(
    'api_contract_naming',
    'Invalid contract name "{0}" in *_api package. Use "*Gateway" for business contracts or "*ExternalNavigator" for navigation.',
  );

  ApiContractNamingRule()
    : super(
        name: code.lowerCaseName,
        description: code.problemMessage,
      );

  @override
  DiagnosticCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final uri = context.libraryElement?.uri;
    if (uri == null || !uri.isScheme('package')) return;

    final pkgName = uri.pathSegments.firstOrNull ?? '';
    if (!pkgName.endsWith('_api')) return;

    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!path.contains('/lib/src/')) return;

    registry.addClassDeclaration(this, _ApiClassNamingVisitor(this));
  }
}

final class _ApiClassNamingVisitor extends SimpleAstVisitor<void> {
  final AnalysisRule rule;

  _ApiClassNamingVisitor(this.rule);

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (node.abstractKeyword == null) return;

    final nameToken = node.namePart.typeName;
    final className = nameToken.lexeme;
    if (Identifier.isPrivateName(className)) return;

    if (className.endsWith('Facade') || className.endsWith('EntryNavigator') || className.endsWith('PublicNavigator')) {
      rule.reportAtToken(nameToken, arguments: [className]);
    }
  }
}
