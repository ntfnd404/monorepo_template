import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/signature_types.dart';

/// Reports navigation imports and explicit navigation types in BLoC files.
///
/// The rule scans `*_bloc.dart`, `*_cubit.dart`, and files under
/// `application/bloc/`. It flags imports from `package:navigation/` or
/// imports ending in `_navigator.dart` or `_routes.dart`. It also flags type
/// references to `RouterDriver` or a type ending in `Navigator`. Static
/// calls such as `Navigator.pop(context)` are checked through the resolved
/// Flutter method, including tear-offs such as `final pop = Navigator.pop;`,
/// prefixed imports and re-exports. Aliases are checked through collections,
/// records, and callbacks, for example `typedef Routes = List<ChatNavigator>;`.
///
/// A local class named `Navigator` is exempt. Project types such as
/// `ChatNavigator` still follow the naming convention.
///
/// Emit state from the BLoC and handle navigation in the UI with a
/// `BlocListener`.
///
/// ### Example
///
/// **Reported**
///
/// ```dart
/// // chat_cubit.dart
/// class ChatCubit extends Cubit<ChatState> {
///   ChatCubit(this.navigator) : super(const ChatState());
///
///   final ChatNavigator navigator;
/// }
/// ```
///
/// **Preferred** in the UI
///
/// ```dart
/// BlocListener<ChatCubit, ChatState>(
///   listener: (context, state) {
///     if (state.roomToOpen case final roomId?) {
///       navigator.openRoom(roomId);
///     }
///   },
///   child: const ChatView(),
/// )
/// ```
final class NoNavigationInBloc extends AnalysisRule {
  /// The diagnostic code for navigation references in BLoC files.
  static const code = LintCode(
    'no_navigation_in_bloc',
    'Do not use navigators or routing packages inside BLoC/Cubit. Emit a state and handle navigation in the UI layer via BlocListener.',
  );

  /// Creates the rule for keeping navigation in the UI layer.
  NoNavigationInBloc()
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
    final isBlocFile =
        path.endsWith('_bloc.dart') ||
        path.endsWith('_cubit.dart') ||
        path.contains(
          '/application/bloc/',
        );

    if (!isBlocFile) return;

    registry.addImportDirective(this, _BlocNavigationImportVisitor(this));
    final visitor = _BlocNavigatorTypeVisitor(this);
    registry.addNamedType(this, visitor);
    registry.addSimpleIdentifier(this, visitor);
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
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final method = node.element;
    if (method is! MethodElement ||
        !method.isStatic ||
        method.enclosingElement?.name != 'Navigator' ||
        !method.library.uri.toString().startsWith('package:flutter/')) {
      return;
    }
    final parent = node.parent;
    rule.reportAtNode(parent is MethodInvocation && node == parent.methodName ? parent : node);
  }

  @override
  void visitNamedType(NamedType node) {
    final element = node.element;
    if (element is TypeParameterElement) return;
    if (_isNavigationType(element)) {
      rule.reportAtNode(node);

      return;
    }
    if (element is! TypeAliasElement) return;
    // Explicit type arguments are visited separately. Only inspect the
    // alias body in Box<ChatNavigator> to avoid a second diagnostic on Box.
    final type = node.typeArguments == null ? node.type : element.aliasedType;
    if (findTypeElement(type, _isNavigationType) != null) rule.reportAtNode(node);
  }

  bool _isNavigationType(Element? element) {
    final name = element?.name;
    if (name == 'Navigator') return element?.library?.uri.toString().startsWith('package:flutter/') == true;

    return name == 'RouterDriver' || name != null && name.endsWith('Navigator');
  }
}
