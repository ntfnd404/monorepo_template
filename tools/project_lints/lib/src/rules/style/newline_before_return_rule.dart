import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

class NewlineBeforeReturnRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'newline_before_return',
    'Add an empty line before the return statement.',
    correctionMessage: 'Insert a blank line before return.',
  );

  NewlineBeforeReturnRule()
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

    final lineInfo = (context.currentUnit ?? context.definingUnit).unit.lineInfo;

    for (var i = 1; i < statements.length; i++) {
      final current = statements[i];
      if (current is! ReturnStatement) continue;

      final previous = statements[i - 1];
      final prevEndLine = lineInfo.getLocation(previous.end).lineNumber;
      final currStartLine = lineInfo.getLocation(current.offset).lineNumber;

      if (currStartLine - prevEndLine < 2) {
        rule.reportAtNode(current);
      }
    }
  }
}
