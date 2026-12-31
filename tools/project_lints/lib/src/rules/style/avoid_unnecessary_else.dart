import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/branches.dart';

/// Warns when an `else` branch follows an `if` branch that always exits
/// early via `return`, `throw`, `break`, or `continue`.
///
/// The check follows the last statement of a block and both branches of a
/// nested `if-else`. The `if` must be a direct child of a block. A negated
/// condition can offer both removal and inversion on the same line.
///
/// ### Example
///
/// **Before**
/// ```dart
/// int compute(bool flag) {
///   if (flag) {
///     return 1;
///   } else {
///     return 0;
///   }
/// }
/// ```
///
/// **After**
/// ```dart
/// int compute(bool flag) {
///   if (flag) {
///     return 1;
///   }
///
///   return 0;
/// }
/// ```
class AvoidUnnecessaryElse extends AnalysisRule {
  /// The diagnostic code reported by this rule.
  static const LintCode code = LintCode(
    'avoid_unnecessary_else',
    'Unnecessary else statement after an early exit.',
    correctionMessage: 'Remove the else keyword and unindent its body.',
  );

  /// Creates an instance of [AvoidUnnecessaryElse].
  AvoidUnnecessaryElse()
    : super(
        name: 'avoid_unnecessary_else',
        description: 'Avoid unnecessary else blocks when the then branch always exits.',
      );

  @override
  bool get canUseParsedResult => true;

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addIfStatement(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final AvoidUnnecessaryElse rule;

  _Visitor(this.rule);

  @override
  void visitIfStatement(IfStatement node) {
    if (!canRemoveElse(node)) return;
    if (hasNegation(node.expression) && canSwapIfBranches(node)) {
      rule.reportAtNode(node.expression);
    } else {
      rule.reportAtToken(node.elseKeyword!);
    }
  }
}
