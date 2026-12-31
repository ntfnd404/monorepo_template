import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/error/error.dart';
import 'package:project_lints/src/common/guard_clauses.dart';

/// Suggests a guard clause when an `if` wraps code with multiple execution paths.
///
/// A guard clause only pays off when the code it would move out a level
/// already forks: somewhere inside it, execution either leaves early (a
/// `return`, a `throw` statement, or a `break` or `continue` that leaves the
/// `if`) or splits into alternatives (an `if` with an `else`, or a `switch`).
/// An `if` whose body doesn't fork only adds an optional step to a single
/// execution path, like the change checks in a `didUpdateWidget`, and is never
/// reported. Neither is a chain of nested `if`s around such a step, which is
/// one optional step behind a compound condition.
///
/// An `if` without an `else`, whose body forks, is reported in two situations.
/// Both can invert the `if` into an early exit and move its body out one level.
///
/// 1. Execution is about to leave a function body or move on to the next
///    loop iteration. The guard uses `return;` or `continue;`. To detect
///    this, the rule follows the ends of blocks, both branches of an `if`,
///    and the ends of `try` and `catch` blocks. A following bare `return;`
///    or `continue;` can serve the same purpose. Function exits require a
///    body that permits a bare return, such as a `void` or `Future<void>`
///    function, a setter, a constructor, or a generator.
/// 2. The `if` body ends in `return` or `throw`, and a second `return` or
///    `throw` ends the same block. The following statement becomes the
///    guard's exit. This works with any function return type.
///
/// Inside a `switch` case, the rule can suggest a `continue;` within a
/// nested loop. The check for a following `return` or `throw` skips case
/// bodies.
///
/// Small bodies are left alone: the `if` is only reported when its body has at
/// least [minimumStatements] statements (not counting a final `return` or
/// `throw`) or contains nested control flow. An `if` that binds variables with
/// `case`, and an `else if`, are never reported.
///
/// Only direct children of blocks can be moved safely. A jump to a label
/// inside the branch does not count as leaving that branch.
///
/// In a chain of nested `if`s that all fork, each one is reported. Fixing the
/// outermost one moves the next into position, so the reports clear one level
/// at a time.
///
/// ### Example
///
/// **Reported**
///
/// ```dart
/// void save(bool isDirty, bool isNew) {
///   if (isDirty) {
///     if (isNew) {
///       insert();
///     } else {
///       update();
///     }
///     notify();
///   }
/// }
/// ```
///
/// **With a guard clause**
///
/// ```dart
/// void save(bool isDirty, bool isNew) {
///   if (!isDirty) return;
///
///   if (isNew) {
///     insert();
///   } else {
///     update();
///   }
///   notify();
/// }
/// ```
///
/// ### Example with a trailing return
///
/// The following `return false;` becomes the guard's exit. The quick fix
/// writes this guard on one line when it fits the formatter page width.
///
/// **Reported**
///
/// ```dart
/// bool tryMove(bool canMove) {
///   if (canMove) {
///     move();
///     notify();
///     return true;
///   }
///   return false;
/// }
/// ```
///
/// **With a guard clause**
///
/// ```dart
/// bool tryMove(bool canMove) {
///   if (!canMove) return false;
///
///   move();
///   notify();
///   return true;
/// }
/// ```
class PreferGuardClauses extends AnalysisRule {
  /// The diagnostic code for a conditional that can become a guard clause.
  static const code = LintCode(
    "prefer_guard_clauses",
    "Invert this 'if' into a guard clause that exits with '{0}'.",
    correctionMessage: "Try 'if (!condition) {0}', then move the body out one level.",
  );

  /// The fewest statements an `if` body needs before it's reported, not counting
  /// a final `return` or `throw`, unless it contains nested control flow.
  static const minimumStatements = GuardClauseVisitor.minimumStatements;

  /// Creates the rule for finding guard clause candidates.
  PreferGuardClauses()
    : super(
        name: "prefer_guard_clauses",
        description: "Use an early return, throw, or continue instead of an 'if' that wraps the rest of a body.",
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addBlockFunctionBody(
      this,
      GuardClauseVisitor((node, exit) {
        final source = exit.next?.toSource() ?? exit.guard;
        final description = source.length <= 40 ? source : "${source.substring(0, 40)}…";
        reportAtOffset(
          node.ifKeyword.offset,
          node.rightParenthesis.end - node.ifKeyword.offset,
          arguments: [description],
        );
      }),
    );
  }
}
