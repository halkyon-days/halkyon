import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';

/// The parts of an environment that merge separately when devices edited it
/// while offline (ADR 0003).
enum EnvironmentField() {
  /// Its name.
  title,

  /// The Ubuntu release its VM runs.
  release,

  /// The VM's processors.
  cpus,

  /// The VM's memory, in MB.
  memoryMb,

  /// The VM's disk, in GB.
  diskGb,

  /// What sets the VM up.
  cloudInit,

  /// Whether each scenario starts in a fresh VM.
  freshVm,
}

/// What a practice environment holds (ADR 0082, D4): one VM for a subject,
/// its size, and the cloud-init that installs its tools, its whole
/// description.
final class const EnvironmentContent({
  /// Its name, such as "Git on Ubuntu".
  required final String title,

  /// The Ubuntu release its VM runs, as Multipass names it.
  final String release = defaultRelease,

  /// The VM's processors.
  final int cpus = 2,

  /// The VM's memory, in MB.
  final int memoryMb = 2048,

  /// The VM's disk, in GB.
  final int diskGb = 10,

  /// The cloud-init that installs its tools; empty for none.
  final String cloudInit = '',

  /// Whether each scenario starts in the VM as it was made, rather than with
  /// its work folder emptied: for those changing the system itself.
  final bool freshVm = false,
}) with Equatable
    implements MergeableContent<EnvironmentField, EnvironmentContent> {
  /// The release a new environment runs: Ubuntu's current LTS.
  static const defaultRelease = '24.04';

  @override
  Object? operator [](EnvironmentField field) => switch (field) {
    EnvironmentField.title => title,
    EnvironmentField.release => release,
    EnvironmentField.cpus => cpus,
    EnvironmentField.memoryMb => memoryMb,
    EnvironmentField.diskGb => diskGb,
    EnvironmentField.cloudInit => cloudInit,
    EnvironmentField.freshVm => freshVm,
  };

  @override
  EnvironmentContent withField(EnvironmentField field, Object? value) =>
      EnvironmentContent(
        title: field == EnvironmentField.title ? value! as String : title,
        release: field == EnvironmentField.release ? value! as String : release,
        cpus: field == EnvironmentField.cpus ? value! as int : cpus,
        memoryMb: field == EnvironmentField.memoryMb ? value! as int : memoryMb,
        diskGb: field == EnvironmentField.diskGb ? value! as int : diskGb,
        cloudInit: field == EnvironmentField.cloudInit
            ? value! as String
            : cloudInit,
        freshVm: field == EnvironmentField.freshVm ? value! as bool : freshVm,
      );

  /// This content as it is stored: the name and release trimmed.
  EnvironmentContent get normalized => EnvironmentContent(
    title: title.trim(),
    release: release.trim(),
    cpus: cpus,
    memoryMb: memoryMb,
    diskGb: diskGb,
    cloudInit: cloudInit,
    freshVm: freshVm,
  );

  @override
  List<Object?> get props => [
    title,
    release,
    cpus,
    memoryMb,
    diskGb,
    cloudInit,
    freshVm,
  ];
}
