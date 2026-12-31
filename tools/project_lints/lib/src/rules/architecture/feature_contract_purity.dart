import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/signature_types.dart';

/// Enforces architectural purity and directional conventions for feature contracts.
///
/// Checks direct imports and public instance members in `_facade.dart`,
/// `_gateway.dart`, `_port.dart` and `_navigator.dart` files. In other feature
/// library files, the class suffix identifies the members to check.
///
/// 1. Contracts must remain pure Dart and must not import `package:flutter/`.
/// 2. Facades, gateways, and ports reserve navigation names such as
///    `openRoom`, `goToProfile`, `navigateBack`, `pushPage`, and `popPage`
///    for navigator contracts.
/// 3. Navigator methods starting with `goTo` or `navigateTo` are treated as
///    outbound navigation. Use the other feature's external navigator.
/// 4. Public field and method types cannot expose `*Dto`, `*Model`, or Flutter's
///    `BuildContext`, including aliases, nested types, records, and callbacks.
///    This includes class and method type parameter bounds. Inferred types
///    are checked at the member or parameter name.
///
/// ### Example
///
/// **Reported**
///
/// ```dart
/// // user_facade.dart
/// import 'package:flutter/material.dart';
///
/// typedef Payload = UserDto;
/// abstract interface class UserFacade {
///   abstract final Payload current;
///   UserDto fetchUser();
///   void goToProfile();
/// }
/// ```
///
/// **Preferred**
///
/// ```dart
/// // user_facade.dart
/// abstract interface class UserFacade {
///   User fetchUser();
/// }
/// ```
final class FeatureContractPurity extends AnalysisRule {
  /// The diagnostic code reported when a feature contract rule is violated.
  static const LintCode code = LintCode(
    'feature_contract_purity',
    'Contract violation: {0}',
  );

  /// Creates an instance of [FeatureContractPurity].
  FeatureContractPurity()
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
    final role = _ContractRole.forFile(path);
    if (role != null) {
      registry.addImportDirective(this, _NoFlutterImportVisitor(this));
    } else if (!RegExp(r'/features/[^/]+/(?:[^/]+/)*lib/').hasMatch(path) || !context.isInLibDir) {
      return;
    }
    final visitor = _ContractMemberVisitor(this, role);
    registry.addClassDeclaration(this, visitor);
    registry.addMethodDeclaration(this, visitor);
    registry.addFieldDeclaration(this, visitor);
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

enum _ContractRole {
  data,
  navigator;

  static _ContractRole? forFile(String path) {
    if (path.endsWith('_navigator.dart')) return navigator;
    if (path.endsWith('_gateway.dart') || path.endsWith('_facade.dart') || path.endsWith('_port.dart')) return data;

    return null;
  }

  static _ContractRole? forClass(AstNode member) {
    final name = member.thisOrAncestorOfType<ClassDeclaration>()?.namePart.typeName.lexeme;
    if (name == null || Identifier.isPrivateName(name)) return null;
    if (name.endsWith('Navigator')) return navigator;
    if (name.endsWith('Gateway') || name.endsWith('Facade') || name.endsWith('Port')) return data;

    return null;
  }
}

final class _ContractMemberVisitor extends SimpleAstVisitor<void> {
  static final _allNavMethodRegex = RegExp(
    r'^(open|goTo|navigate|push|pop)([A-Z]|$)',
  );
  static final _outboundNavMethodRegex = RegExp(r'^(goTo|navigateTo)([A-Z]|$)');

  const _ContractMemberVisitor(this.rule, this.fileRole);

  final AnalysisRule rule;
  final _ContractRole? fileRole;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (Identifier.isPrivateName(node.namePart.typeName.lexeme)) return;
    if ((fileRole ?? _ContractRole.forClass(node)) == null) return;
    node.namePart.typeParameters?.accept(_SignatureVisitor(rule));
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    if (node.isStatic || (fileRole ?? _ContractRole.forClass(node)) == null) return;
    final fields = node.fields.variables.where((field) => !Identifier.isPrivateName(field.name.lexeme));
    if (fields.isEmpty) return;
    final declared = node.fields.type;
    if (declared != null) {
      declared.accept(_SignatureVisitor(rule));

      return;
    }
    for (final field in fields) {
      final violation = _forbiddenType(field.declaredFragment?.element.type);
      if (violation != null) {
        rule.reportAtToken(field.name, arguments: ['Do not expose "$violation" in public contract fields.']);
      }
    }
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.isStatic || Identifier.isPrivateName(node.name.lexeme)) return;
    final role = fileRole ?? _ContractRole.forClass(node);
    if (role == null) return;

    final methodName = node.name.lexeme;

    if (role == _ContractRole.data && _allNavMethodRegex.hasMatch(methodName)) {
      rule.reportAtNode(
        node,
        arguments: [
          'Method "$methodName" looks like navigation. Move navigation to *Navigator or *ExternalNavigator.',
        ],
      );
    }

    if (role == _ContractRole.navigator && _outboundNavMethodRegex.hasMatch(methodName)) {
      rule.reportAtNode(
        node,
        arguments: [
          'Method "$methodName" defines outbound cross-feature navigation. Inject <OtherFeature>ExternalNavigator from *_api instead.',
        ],
      );
    }

    final types = _SignatureVisitor(rule);
    final declared = node.returnType;
    if (declared == null) {
      types.checkInferred(node.name, node.declaredFragment?.element.returnType);
    } else {
      declared.accept(types);
    }
    node.typeParameters?.accept(types);
    for (final parameter in node.parameters?.parameters ?? const <FormalParameter>[]) {
      final name = parameter.name;
      if (!parameter.isExplicitlyTyped && name != null) {
        types.checkInferred(name, parameter.declaredFragment?.element.type);
      }
      parameter.type?.accept(types);
      parameter.functionTypedSuffix?.accept(types);
    }
  }
}

final class _SignatureVisitor extends RecursiveAstVisitor<void> {
  _SignatureVisitor(this.rule);

  final AnalysisRule rule;
  int _reports = 0;

  void checkInferred(Token name, DartType? type) {
    final violation = _forbiddenType(type);
    if (violation != null) {
      rule.reportAtToken(name, arguments: ['Do not expose "$violation" in public contract signatures.']);
    }
  }

  @override
  void visitNamedType(NamedType node) {
    if (node.type is TypeParameterType) return;
    final before = _reports;
    super.visitNamedType(node);
    // Prefer the explicit argument in Identity<UserDto> over its alias.
    if (_reports != before) return;
    final name = node.name.lexeme;
    final violation = _infraName(name) ? name : _forbiddenType(node.type);
    if (violation != null) {
      _reports++;
      rule.reportAtToken(node.name, arguments: ['Do not expose "$violation" in public contract signatures.']);
    }
  }
}

bool _infraName(String name) => name.endsWith('Dto') || name.endsWith('Model');

String? _forbiddenType(DartType? type) => findTypeElement(type, (element) {
  final name = element.name;

  return name != null &&
      (_infraName(name) ||
          name == 'BuildContext' && element.library?.uri.toString().startsWith('package:flutter/') == true);
})?.name;
