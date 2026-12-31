import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/branches.dart';

/// Warns when an `if-else` statement uses a negated condition (`!` or `!=`).
///
/// Repeated negations and outer parentheses are simplified in one edit.
/// Positive conditions improve readability when both branches are present.
/// Guard clauses, `if-case` statements, and `else if` chains are ignored.
///
/// ### Example
///
/// **Before**
/// ```dart
/// int resolve(int? value) {
///   if (value != null) {
///     return value;
///   } else {
///     return 0;
///   }
/// }
/// ```
///
/// **After**
/// ```dart
/// int resolve(int? value) {
///   if (value == null) {
///     return 0;
///   } else {
///     return value;
///   }
/// }
/// ```
class AvoidNegatedConditions extends AnalysisRule {
  /// The diagnostic code reported by this rule.
  static const LintCode code = LintCode(
    'avoid_negated_conditions',
    'Avoid negated conditions in if-else statements.',
    correctionMessage: 'Simplify the condition and swap branches if needed.',
  );

  /// Creates an instance of [AvoidNegatedConditions].
  AvoidNegatedConditions()
    : super(
        name: 'avoid_negated_conditions',
        description: 'Prefer positive conditions when an else branch is present.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  bool get canUseParsedResult => true;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addIfStatement(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final AvoidNegatedConditions rule;

  _Visitor(this.rule);

  @override
  void visitIfStatement(IfStatement node) {
    final condition = node.expression;
    if (hasNegation(condition) && canSwapIfBranches(node)) {
      rule.reportAtNode(condition);
    }
  }
}
