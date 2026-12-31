import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

// A newline may keep a standalone ignore directive on its own line.
final _leadingSpaces = RegExp(r'^[ \t]+');

/// Removes outer negations and tracks which branch the positive condition selects.
({String text, bool swap}) positiveCondition(Expression expression, String source) {
  Expression root = expression;
  bool swap = false;
  final before = StringBuffer();
  String after = '';
  while (true) {
    if (root is ParenthesizedExpression) {
      before.write(source.substring(root.leftParenthesis.end, root.expression.offset));
      after = source.substring(root.expression.end, root.rightParenthesis.offset) + after;
      root = root.expression;
    } else if (root is PrefixExpression && root.operator.type == TokenType.BANG) {
      before.write(source.substring(root.operator.end, root.operand.offset));
      root = root.operand;
      swap = !swap;
    } else {
      break;
    }
  }
  String text = source.substring(root.offset, root.end);
  if (root is BinaryExpression && root.operator.type == TokenType.BANG_EQ) {
    text = _replaceOperator(root, source, '==');
    swap = !swap;
  }

  return (text: '$before$text$after'.replaceFirst(_leadingSpaces, ''), swap: swap);
}

/// Negates a guard condition while retaining comments around its operators.
String invertedGuard(Expression expression, String source) {
  final root = expression.unParenthesized;
  final text = source.substring(expression.offset, expression.end);
  if (root is PrefixExpression && root.operator.type == TokenType.BANG) {
    return text
        .replaceRange(root.operator.offset - expression.offset, root.operator.end - expression.offset, '')
        .replaceFirst(_leadingSpaces, '');
  }
  if (root is BinaryExpression && (root.operator.type == TokenType.EQ_EQ || root.operator.type == TokenType.BANG_EQ)) {
    return source.substring(expression.offset, root.offset) +
        _replaceOperator(root, source, root.operator.type == TokenType.EQ_EQ ? '!=' : '==') +
        source.substring(root.end, expression.end);
  }

  return switch (expression) {
    SimpleIdentifier() ||
    PrefixedIdentifier() ||
    PropertyAccess() ||
    MethodInvocation() ||
    IndexExpression() ||
    ParenthesizedExpression() => '!$text',
    _ => '!($text)',
  };
}

String _replaceOperator(BinaryExpression expression, String source, String operator) {
  final token = expression.operator;
  final left = source.substring(expression.offset, token.offset);
  final right = source.substring(token.end, expression.end);
  final before = token.offset == expression.leftOperand.end ? ' ' : '';
  final after = token.end == expression.rightOperand.offset ? ' ' : '';

  return '$left$before$operator$after$right';
}
