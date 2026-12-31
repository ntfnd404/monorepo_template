import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

/// Whether the parser recovered a complete token sequence for this statement.
bool isComplete(Statement statement) {
  for (Token? token = statement.beginToken; token != null && !token.isEof; token = token.next) {
    if (token.isSynthetic) return false;
    if (token == statement.endToken) return true;
  }

  return false;
}

/// Whether the outer expression is a negation, ignoring redundant parentheses.
bool hasNegation(Expression expression) {
  final root = expression.unParenthesized;

  return root is PrefixExpression && root.operator.type == TokenType.BANG ||
      root is BinaryExpression && root.operator.type == TokenType.BANG_EQ;
}

/// Whether [statement] has branches that can be swapped with its condition.
bool canSwapIfBranches(IfStatement statement) {
  final elseStatement = statement.elseStatement;
  final parent = statement.parent;

  return statement.caseClause == null &&
      elseStatement != null &&
      elseStatement is! IfStatement &&
      !(parent is IfStatement && parent.elseStatement == statement) &&
      isComplete(statement);
}

/// Whether lifting the else branch preserves control flow.
bool canRemoveElse(IfStatement node) =>
    node.parent is Block && node.elseStatement != null && _alwaysExits(node.thenStatement) && isComplete(node);

bool _alwaysExits(Statement statement) {
  if (statement is ReturnStatement || statement is BreakStatement || statement is ContinueStatement) {
    return true;
  }
  if (statement is ExpressionStatement && statement.expression is ThrowExpression) {
    return true;
  }
  if (statement is Block) {
    final statements = statement.statements;

    return statements.isNotEmpty && _alwaysExits(statements.last);
  }
  if (statement is IfStatement && statement.elseStatement != null) {
    return _alwaysExits(statement.thenStatement) && _alwaysExits(statement.elseStatement!);
  }

  return false;
}
