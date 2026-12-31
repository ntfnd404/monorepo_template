/// Shared static analysis rules, code style, and architectural conventions.
library;

export 'package:project_lints/src/fixes/convert_to_guard_clause.dart';
export 'package:project_lints/src/fixes/insert_newline_before_return.dart';
export 'package:project_lints/src/fixes/invert_negated_condition.dart';
export 'package:project_lints/src/fixes/remove_unnecessary_else.dart';
export 'package:project_lints/src/rules/architecture/feature_contract_purity.dart';
export 'package:project_lints/src/rules/architecture/no_navigation_in_bloc.dart';
export 'package:project_lints/src/rules/architecture/no_raw_environment_lookup.dart';
export 'package:project_lints/src/rules/conventions/api_contract_naming.dart';
export 'package:project_lints/src/rules/style/avoid_negated_conditions.dart';
export 'package:project_lints/src/rules/style/avoid_unnecessary_else.dart';
export 'package:project_lints/src/rules/style/newline_before_return.dart';
export 'package:project_lints/src/rules/style/prefer_guard_clauses.dart';
