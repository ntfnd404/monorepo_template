import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/return_gap.dart';

/// Requires vertical separation before a `return` that follows another
/// statement in the same block.
///
/// A blank line must occur outside comments. A comment attached to the
/// return can follow the blank line. The first statement is exempt.
///
/// ### Example
///
/// **Reported**
///
/// ```dart
/// int increment(int value) {
///   final result = value + 1;
///   return result;
/// }
/// ```
///
/// **Preferred**
///
/// ```dart
/// int increment(int value) {
///   final result = value + 1;
///
///   return result;
/// }
/// ```
class NewlineBeforeReturn extends AnalysisRule {
  /// The diagnostic code reported on a return that needs separation.
  static const LintCode code = LintCode(
    'newline_before_return',
    'Add an empty line before the return statement.',
    correctionMessage: 'Insert a blank line before return.',
  );

  /// Creates the rule for spacing before return statements.
  NewlineBeforeReturn()
    : super(
        name: 'newline_before_return',
        description: 'Enforces a blank line before return statements.',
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
    final visitor = _Visitor(this, context);
    registry.addBlock(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitBlock(Block node) {
    final statements = node.statements;
    if (statements.length < 2) return;

    final source = (context.currentUnit ?? context.definingUnit).content;

    for (int i = 1; i < statements.length; i++) {
      final current = statements[i];
      if (current is! ReturnStatement) continue;

      final previous = statements[i - 1];
      if (returnGap(previous, current, source) != null) {
        rule.reportAtNode(current);
      }
    }
  }
}
