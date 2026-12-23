import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';

/// A plan as the person's devices keep it: its id and what it is, or
/// [content] null where it doesn't open here: shown as locked, never half.
final class const StoredPlan(final String id, final PlanContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
