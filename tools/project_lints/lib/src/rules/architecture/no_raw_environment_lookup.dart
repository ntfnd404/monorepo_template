import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

/// Reports direct calls to `String.fromEnvironment`, `bool.fromEnvironment`,
/// `bool.hasEnvironment`, and `int.fromEnvironment` in library code.
///
/// Application sources under
/// `apps/<app>/lib/src/environment/*_environment_source.dart` may read
/// compile-time values. Each part uses its own path. Prefixed names,
/// implicit constants and shorthand constructors are checked.
/// Application consumers get parsed configuration from
/// the environment loader.
///
/// ### Example
///
/// **Reported** in `lib/src/startup/configure_app.dart`
///
/// ```dart
/// const profile = String.fromEnvironment('APP_PROFILE');
/// const bool hasProfile = .hasEnvironment('APP_PROFILE');
/// ```
///
/// **Allowed** in `apps/admin_app/lib/src/environment/app_environment_source.dart`
///
/// ```dart
/// const profile = String.fromEnvironment('APP_PROFILE');
/// ```
final class NoRawEnvironmentLookup extends AnalysisRule {
  /// The diagnostic code for a raw compile-time environment read.
  static const code = LintCode(
    'no_raw_environment_lookup',
    'Read compile-time environment values only from an app environment loader.',
  );

  /// Creates the rule for compile-time environment sources.
  NoRawEnvironmentLookup()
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
    final visitor = _EnvironmentLookupVisitor(this, context);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addDotShorthandConstructorInvocation(this, visitor);
  }
}

final class _EnvironmentLookupVisitor extends SimpleAstVisitor<void> {
  const _EnvironmentLookupVisitor(this.rule, this.context);

  static final _approved = RegExp(r'/apps/[^/]+/lib/src/environment/[^/]+_environment_source\.dart$');

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) => _check(node, node.constructorName.element);

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) => _check(node, node.element);

  void _check(AstNode node, ConstructorElement? constructor) {
    if (constructor == null || !constructor.library.isDartCore) return;
    if (constructor.name != 'fromEnvironment' && constructor.name != 'hasEnvironment') return;
    final file = (context.currentUnit ?? context.definingUnit).file;
    final lib = context.package?.root.getFolder('lib');
    if (!(lib?.contains(file.path) ?? context.isInLibDir)) return;
    if (_approved.hasMatch(file.path.replaceAll('\\', '/'))) return;
    final type = constructor.enclosingElement.name;
    if (constructor.name == 'fromEnvironment' && const {'String', 'bool', 'int'}.contains(type) ||
        constructor.name == 'hasEnvironment' && type == 'bool') {
      rule.reportAtNode(node);
    }
  }
}
