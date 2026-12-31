import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Finds a matching type in a resolved signature, including types hidden
/// behind aliases. Type parameter bounds are checked at their declaration.
Element? findTypeElement(DartType? type, bool Function(Element) matches) {
  if (type == null || type is TypeParameterType) return null;
  final alias = type.alias?.element;
  if (alias != null && matches(alias)) return alias;
  final element = type.element;
  if (element != null && matches(element)) return element;

  final nested = switch (type) {
    InterfaceType() => type.typeArguments,
    FunctionType() => [
      type.returnType,
      for (final parameter in type.typeParameters) ?parameter.bound,
      for (final parameter in type.formalParameters) parameter.type,
    ],
    RecordType() => [
      for (final field in type.positionalFields) field.type,
      for (final field in type.namedFields) field.type,
    ],
    _ => const <DartType>[],
  };
  for (final child in nested) {
    final match = findTypeElement(child, matches);
    if (match != null) return match;
  }

  return null;
}
