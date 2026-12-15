import 'package:material_ui/material_ui.dart';
import 'package:stepup/controllers/step_controller.dart';

/// Inherited notifier exposing [StepController] to the widget tree.
class StepControllerScope extends InheritedNotifier<StepController> {
  const StepControllerScope({
    super.key,
    required StepController controller,
    required super.child,
  }) : super(notifier: controller);

  static StepController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<StepControllerScope>();
    assert(scope != null, 'No StepControllerScope found in context.');
    return scope!.notifier!;
  }

  static StepController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<StepControllerScope>()
        ?.notifier;
  }
}
