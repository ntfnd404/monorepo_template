import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:project_lints/src/common/branches.dart';

/// How control leaves the body that a statement is the tail of.
enum _Exit {
  /// The statement is the tail of a function body: a guard would `return;`.
  functionReturn("return;"),

  /// The statement is the tail of a loop body: a guard would `continue;`.
  loopContinue("continue;");

  const _Exit(this.guard);

  /// The statement that a guard clause would exit with.
  final String guard;
}

/// The exit selected by the same control-flow scan used for diagnostics.
typedef GuardExit = ({String guard, Statement? next});

/// Rechecks the selected statement against its enclosing function.
GuardExit? guardExitFor(IfStatement target) {
  final body = target.thisOrAncestorOfType<BlockFunctionBody>();
  if (body == null) return null;
  GuardExit? result;
  GuardClauseVisitor((node, exit) {
    if (node == target) result = exit;
  }).visitBlockFunctionBody(body);

  return result;
}

/// Finds eligible guard clauses and reports their exits to the caller.
final class GuardClauseVisitor extends SimpleAstVisitor<void> {
  /// The minimum statement count for a body without nested control flow.
  static const minimumStatements = 2;

  /// Creates a visitor that calls [report] for each eligible conditional.
  GuardClauseVisitor(this.report);

  /// The callback for a conditional and its selected exit.
  final void Function(IfStatement, GuardExit) report;

  @override
  void visitBlockFunctionBody(BlockFunctionBody node) {
    final exit = _allowsBareReturn(node) ? _Exit.functionReturn : null;
    _scan(node.block, tail: exit, inSwitchCase: false);
  }

  /// Whether a bare `return;` is allowed in [body], given its function's
  /// declared return type.
  bool _allowsBareReturn(BlockFunctionBody body) {
    if (body.isGenerator) {
      return true;
    }

    final DartType? returnType;
    switch (body.parent) {
      case ConstructorDeclaration(:final factoryKeyword):
        return factoryKeyword == null;
      case MethodDeclaration(isSetter: true):
        return true;
      case MethodDeclaration(:final declaredFragment):
        returnType = declaredFragment?.element.returnType;
      case FunctionExpression(
        parent: FunctionDeclaration(:final declaredFragment),
      ):
        returnType = declaredFragment?.element.returnType;
      case FunctionExpression(:final staticType):
        returnType = staticType is FunctionType ? staticType.returnType : null;
      default:
        return false;
    }

    if (returnType is VoidType) {
      return true;
    }
    if (!body.isAsynchronous || returnType is! InterfaceType) {
      return false;
    }

    return (returnType.isDartAsyncFuture || returnType.isDartAsyncFutureOr) &&
        returnType.typeArguments.single is VoidType;
  }

  /// Checks [statement], and every statement nested inside it, for an `if`
  /// that could become a guard clause.
  ///
  /// [tail] is how control leaves the enclosing body when [statement] is in
  /// tail position, or `null` when something else can run after [statement].
  ///
  /// [inSwitchCase] is whether [statement] is inside a `switch` case, where no
  /// guard clause that exits the function is suggested.
  void _scan(
    Statement statement, {
    required _Exit? tail,
    required bool inSwitchCase,
  }) {
    switch (statement) {
      case Block(:final statements):
        for (int i = 0; i < statements.length; i += 1) {
          final child = statements[i];
          final childTail = tail != null && _isFollowedOnlyByExit(statements, i, tail) ? tail : null;
          if (child is IfStatement && childTail == null && !inSwitchCase && i == statements.length - 2) {
            _checkTrailingExit(child, statements.last);
          }
          _scan(child, tail: childTail, inSwitchCase: inSwitchCase);
        }
      case IfStatement():
        if (tail != null && _isGuardCandidate(statement, requireExitingBody: false)) {
          final statements = (statement.parent as Block).statements;
          report(statement, (guard: tail.guard, next: statements.last == statement ? null : statements.last));
        }
        _scan(statement.thenStatement, tail: tail, inSwitchCase: inSwitchCase);
        final elseStatement = statement.elseStatement;
        if (elseStatement != null) {
          // An `else if` without an `else` would need its guard clause inside
          // the outer `else`, which isn't an improvement.
          _scan(
            elseStatement,
            tail: elseStatement is IfStatement ? null : tail,
            inSwitchCase: inSwitchCase,
          );
        }
      case TryStatement():
        _scan(statement.body, tail: tail, inSwitchCase: inSwitchCase);
        for (final catchClause in statement.catchClauses) {
          _scan(catchClause.body, tail: tail, inSwitchCase: inSwitchCase);
        }
        final finallyBlock = statement.finallyBlock;
        if (finallyBlock != null) {
          _scan(finallyBlock, tail: null, inSwitchCase: inSwitchCase);
        }
      case ForStatement(:final body):
      case WhileStatement(:final body):
      case DoStatement(:final body):
        // A `continue;` guard is fine in a loop inside a switch case, because
        // it doesn't leave the case. A trailing `return` or `throw` still does.
        _scan(body, tail: _Exit.loopContinue, inSwitchCase: inSwitchCase);
      case SwitchStatement(:final members):
        for (final member in members) {
          for (final caseStatement in member.statements) {
            _scan(caseStatement, tail: null, inSwitchCase: true);
          }
        }
      case LabeledStatement(statement: final labeled):
        _scan(labeled, tail: null, inSwitchCase: inSwitchCase);
      default:
        // No nested statements, other than in nested functions, which are
        // checked on their own.
        break;
    }
  }

  /// Reports [node] if its body ends with a `return` or `throw`, and it's
  /// followed only by [next], another `return` or `throw`.
  void _checkTrailingExit(IfStatement node, Statement next) {
    if (!_isReturnOrThrow(next) || !isComplete(next) || !_isGuardCandidate(node, requireExitingBody: true)) {
      return;
    }

    report(node, (guard: '', next: next));
  }

  /// Whether `statements[index]` is the last statement, or is followed only by
  /// a bare [exit] statement.
  bool _isFollowedOnlyByExit(
    List<Statement> statements,
    int index,
    _Exit exit,
  ) {
    final last = statements.length - 1;
    if (index == last) {
      return true;
    }
    if (index != last - 1) {
      return false;
    }

    final next = statements[last];
    if (!isComplete(next)) return false;

    return switch (exit) {
      _Exit.functionReturn => next is ReturnStatement && next.expression == null,
      _Exit.loopContinue => next is ContinueStatement && next.label == null,
    };
  }

  /// Whether [node] has the shape of an `if` that should become a guard
  /// clause, given that its position allows one.
  ///
  /// When [requireExitingBody] is true, the body must end with a `return` or
  /// `throw`.
  bool _isGuardCandidate(IfStatement node, {required bool requireExitingBody}) {
    if (node.parent is! Block || node.elseStatement != null || node.caseClause != null) return false;

    final body = node.thenStatement;
    List<Statement> statements = body is Block ? body.statements : [body];
    final endsWithExit = statements.isNotEmpty && _isReturnOrThrow(statements.last);
    if (requireExitingBody && !endsWithExit) {
      return false;
    }
    if (endsWithExit) {
      statements = statements.sublist(0, statements.length - 1);
    }
    if (!isComplete(node)) return false;
    if (!_Fork.isIn(body)) {
      // Without a fork, the `if` only adds an optional step to a single
      // execution path, and a guard clause would hide that.
      return false;
    }

    return statements.length >= minimumStatements || statements.any(_isControlFlow);
  }

  bool _isReturnOrThrow(Statement statement) =>
      statement is ReturnStatement || (statement is ExpressionStatement && statement.expression is ThrowExpression);

  bool _isControlFlow(Statement statement) => switch (statement) {
    Block() ||
    IfStatement() ||
    ForStatement() ||
    WhileStatement() ||
    DoStatement() ||
    SwitchStatement() ||
    TryStatement() => true,
    _ => false,
  };
}

/// Finds a fork in execution paths within a statement: somewhere that control
/// either leaves the statement early, or splits into alternatives.
///
/// Forks are a `return`, a `throw` statement, a `break` or `continue` that
/// leaves the statement, an `if` with an `else`, and a `switch`. Nested
/// functions aren't searched.
class _Fork extends RecursiveAstVisitor<void> {
  /// Whether [statement] contains a fork.
  static bool isIn(Statement statement) {
    final finder = _Fork(statement);
    statement.accept(finder);

    return finder._found;
  }

  bool _found = false;

  _Fork(this.branch);
  final Statement branch;

  bool _leavesBranch(AstNode? target) => target != null && (target.offset < branch.offset || target.end > branch.end);

  @override
  void visitReturnStatement(ReturnStatement node) => _found = true;

  @override
  void visitExpressionStatement(ExpressionStatement node) {
    if (node.expression is ThrowExpression) {
      _found = true;
    }
  }

  @override
  void visitBreakStatement(BreakStatement node) {
    if (_leavesBranch(node.target)) _found = true;
  }

  @override
  void visitContinueStatement(ContinueStatement node) {
    if (_leavesBranch(node.target)) _found = true;
  }

  @override
  void visitIfStatement(IfStatement node) {
    if (node.elseStatement != null) {
      _found = true;

      return;
    }
    super.visitIfStatement(node);
  }

  @override
  void visitSwitchStatement(SwitchStatement node) => _found = true;

  @override
  void visitFunctionExpression(FunctionExpression node) {
    // A nested function's exits don't fork this one.
  }

  @override
  void visitFunctionDeclarationStatement(FunctionDeclarationStatement node) {
    // A nested function's exits don't fork this one.
  }
}
