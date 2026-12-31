import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

/// Enforces architectural purity and directional conventions for feature contracts.
///
/// Applies to files ending with `_facade.dart`, `_gateway.dart`, `_port.dart`,
/// or `_navigator.dart` and enforces the following constraints:
///
/// 1. Contracts must remain pure Dart and must not import `package:flutter/`.
/// 2. Facades, gateways, and ports must not declare navigation methods
///    (`open*`, `goTo*`, `navigate*`, `push*`, `pop*`).
/// 3. Navigators must not declare outbound cross-feature navigation methods
///    (`goTo*`, `navigateTo*`).
/// 4. Public contract signatures must not expose infrastructure types
///    ending with `Dto` or `Model`.
///
/// **BAD:**
/// ```dart
/// // user_facade.dart
/// import 'package:flutter/material.dart';
///
/// abstract interface class UserFacade {
///   Future<UserDto> fetchUser();
///   void goToProfile();
/// }
/// ```
///
/// **GOOD:**
/// ```dart
/// // user_facade.dart
/// abstract interface class UserFacade {
///   Future<User> fetchUser();
/// }
/// ```
final class FeatureContractPurityRule extends AnalysisRule {
  /// The diagnostic code reported when a feature contract rule is violated.
  static const LintCode code = LintCode(
    'feature_contract_purity',
    'Contract violation: {0}',
  );

  /// Creates an instance of [FeatureContractPurityRule].
  FeatureContractPurityRule()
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
    final isDataContract =
        path.endsWith('_facade.dart') ||
        path.endsWith('_gateway.dart') ||
        path.endsWith(
          '_port.dart',
        );
    final isNavigatorContract = path.endsWith('_navigator.dart');

    if (!isDataContract && !isNavigatorContract) return;

    registry.addImportDirective(
      this,
      _NoFlutterImportVisitor(this),
    );
    registry.addMethodDeclaration(
      this,
      _ContractMethodVisitor(
        rule: this,
        isDataContract: isDataContract,
        isNavigatorContract: isNavigatorContract,
      ),
    );
  }
}

final class _NoFlutterImportVisitor extends SimpleAstVisitor<void> {
  const _NoFlutterImportVisitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue ?? '';
    if (uri.startsWith('package:flutter/')) {
      rule.reportAtNode(
        node,
        arguments: [
          'Facades, Gateways, Ports, and Navigators must remain pure Dart without Flutter SDK imports.',
        ],
      );
    }
  }
}

final class _ContractMethodVisitor extends SimpleAstVisitor<void> {
  static final _allNavMethodRegex = RegExp(
    r'^(open|goTo|navigate|push|pop)([A-Z]|$)',
  );
  static final _outboundNavMethodRegex = RegExp(r'^(goTo|navigateTo)([A-Z]|$)');
  static final _infraTypeRegex = RegExp(r'(Dto|Model)(<|$|\?)');

  const _ContractMethodVisitor({
    required this.rule,
    required this.isDataContract,
    required this.isNavigatorContract,
  });

  final AnalysisRule rule;
  final bool isDataContract;
  final bool isNavigatorContract;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.isStatic || Identifier.isPrivateName(node.name.lexeme)) return;

    final methodName = node.name.lexeme;

    if (isDataContract && _allNavMethodRegex.hasMatch(methodName)) {
      rule.reportAtNode(
        node,
        arguments: [
          'Method "$methodName" looks like navigation. Move navigation to *Navigator or *ExternalNavigator.',
        ],
      );
    }

    if (isNavigatorContract && _outboundNavMethodRegex.hasMatch(methodName)) {
      rule.reportAtNode(
        node,
        arguments: [
          'Method "$methodName" defines outbound cross-feature navigation. Inject <OtherFeature>ExternalNavigator from *_api instead.',
        ],
      );
    }

    final returnType = node.returnType;
    if (returnType != null) {
      final returnTypeSource = returnType.toSource();
      if (_infraTypeRegex.hasMatch(returnTypeSource)) {
        rule.reportAtNode(
          returnType,
          arguments: [
            'Do not expose DTO/Model ("$returnTypeSource") in contract signatures. Use domain or public contract models.',
          ],
        );
      }
    }

    final params = node.parameters?.parameters ?? const <FormalParameter>[];
    for (final param in params) {
      final paramSource = param.toSource();
      if (_infraTypeRegex.hasMatch(paramSource)) {
        rule.reportAtNode(
          param,
          arguments: [
            'Do not accept DTO/Model ("$paramSource") in contract parameters.',
          ],
        );
      }
    }
  }
}
