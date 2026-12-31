import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Checks public abstract contract names in feature API packages.
///
/// Classes under `features/<feature>/*_api/lib/src/` must end in
/// `Gateway` or `ExternalNavigator`. Private and concrete classes are exempt.
/// Infrastructure packages can use their own contract names.
///
/// ### Example
///
/// **Reported** in `chat_api/lib/src/chat_facade.dart`
///
/// ```dart
/// abstract interface class ChatFacade {
///   Future<int> unreadCount();
/// }
/// ```
///
/// **Preferred** in `chat_api/lib/src/chat_gateway.dart`
///
/// ```dart
/// abstract interface class ChatGateway {
///   Future<int> unreadCount();
/// }
/// ```
final class ApiContractNaming extends AnalysisRule {
  /// The diagnostic code for an invalid feature contract name.
  static const code = LintCode(
    'api_contract_naming',
    'Invalid contract name "{0}" in *_api package. Use "*Gateway" for business contracts or "*ExternalNavigator" for navigation.',
  );

  /// Creates the rule for naming public feature contracts.
  ApiContractNaming()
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
    final path = context.definingUnit.file.path.replaceAll('\\', '/');
    if (!RegExp(r'/features/[^/]+/[^/]+_api/lib/src/').hasMatch(path)) return;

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

    if (!className.endsWith('Gateway') && !className.endsWith('ExternalNavigator')) {
      rule.reportAtToken(nameToken, arguments: [className]);
    }
  }
}
