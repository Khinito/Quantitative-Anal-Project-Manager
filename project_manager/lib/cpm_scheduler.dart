enum DurationUnit { hours, days, weeks }

extension DurationUnitExtension on DurationUnit {
  String get label {
    switch (this) {
      case DurationUnit.hours:
        return 'hours';
      case DurationUnit.days:
        return 'days';
      case DurationUnit.weeks:
        return 'weeks';
    }
  }

  /// Convert a user-entered value in this unit to canonical days (doubles).
  /// 1 day = 24 hours, 1 week = 7 days.
  double toDays(double value) {
    switch (this) {
      case DurationUnit.hours:
        return value / 24.0;
      case DurationUnit.days:
        return value;
      case DurationUnit.weeks:
        return value * 7.0;
    }
  }

  /// Convert canonical days back to this unit for display.
  double fromDays(double days) {
    switch (this) {
      case DurationUnit.hours:
        return days * 24.0;
      case DurationUnit.days:
        return days;
      case DurationUnit.weeks:
        return days / 7.0;
    }
  }

  /// Format a canonical days value into this unit's display string.
  String formatDays(double days, {int decimals = 1}) {
    final converted = fromDays(days);
    return '${converted.toStringAsFixed(decimals)} ${label}';
  }
}

class CPMTask {
  CPMTask({
    required this.id,
    required this.name,
    required this.durationDays,
    List<String>? dependencies,
    DurationUnit? inputUnit,
  })  : dependencies = dependencies ?? [],
        inputUnit = inputUnit ?? DurationUnit.days,
        es = 0.0,
        ef = 0.0,
        ls = 0.0,
        lf = 0.0,
        slack = 0.0,
        isCritical = false;

  final String id;
  String name;

  /// Duration stored in canonical days (double) for all CPM math.
  double durationDays;

  /// The unit the user originally entered this task's duration in.
  /// Used to display ES/EF/LS/LF/slack in the same unit per task.
  DurationUnit inputUnit;

  List<String> dependencies;

  double es;
  double ef;
  double ls;
  double lf;
  double slack;
  bool isCritical;

  /// Display duration in its own input unit.
  String get durationDisplay {
    final v = inputUnit.fromDays(durationDays);
    final decimals = (v == v.roundToDouble()) ? 0 : 1;
    return '${v.toStringAsFixed(decimals)} ${inputUnit.label}';
  }

  /// Format any canonical days value in this task's own unit.
  String formatInUnit(double days, {int decimals = 1}) =>
      inputUnit.formatDays(days, decimals: decimals);

  CPMTask copyWith({
    String? id,
    String? name,
    double? durationDays,
    List<String>? dependencies,
    DurationUnit? inputUnit,
    double? es,
    double? ef,
    double? ls,
    double? lf,
    double? slack,
    bool? isCritical,
  }) {
    return CPMTask(
      id: id ?? this.id,
      name: name ?? this.name,
      durationDays: durationDays ?? this.durationDays,
      dependencies: dependencies ?? List<String>.from(this.dependencies),
      inputUnit: inputUnit ?? this.inputUnit,
    )
      ..es = es ?? this.es
      ..ef = ef ?? this.ef
      ..ls = ls ?? this.ls
      ..lf = lf ?? this.lf
      ..slack = slack ?? this.slack
      ..isCritical = isCritical ?? this.isCritical;
  }
}

class CPMScheduleResult {
  CPMScheduleResult({
    required this.tasks,
    required this.projectDurationDays,
    required this.criticalPath,
    required this.topologicalOrder,
    this.validationError,
  });

  final List<CPMTask> tasks;
  final List<CPMTask> topologicalOrder;
  final List<CPMTask> criticalPath;
  final double projectDurationDays;
  final String? validationError;
}

class CPMScheduler {
  static CPMScheduleResult compute(List<CPMTask> tasks) {
    final validationError = _validateTasks(tasks);
    if (validationError != null) {
      return CPMScheduleResult(
        tasks: [],
        topologicalOrder: [],
        criticalPath: [],
        projectDurationDays: 0,
        validationError: validationError,
      );
    }

    final taskMap = {for (var task in tasks) task.id: task.copyWith()};
    final order = _topologicalSort(taskMap.values.toList());
    if (order == null) {
      return CPMScheduleResult(
        tasks: [],
        topologicalOrder: [],
        criticalPath: [],
        projectDurationDays: 0,
        validationError: 'Circular dependency detected.',
      );
    }

    _forwardPass(order, taskMap);
    final projectDuration = order
        .map((task) => task.ef)
        .fold<double>(0.0, (prev, v) => v > prev ? v : prev);
    _backwardPass(order, taskMap, projectDuration);

    final computed = order.map((task) => taskMap[task.id]!.copyWith()).toList();
    final criticalPath = _traceCriticalPath(computed);

    return CPMScheduleResult(
      tasks: computed,
      topologicalOrder: computed,
      criticalPath: criticalPath,
      projectDurationDays: projectDuration,
      validationError: null,
    );
  }

  static String? _validateTasks(List<CPMTask> tasks) {
    final ids = tasks.map((task) => task.id).toSet();
    final lowerNames = <String>{};

    for (final task in tasks) {
      if (task.name.trim().isEmpty) {
        return 'All tasks must have a non-empty name.';
      }
      if (task.durationDays <= 0) {
        return 'All tasks must have a duration greater than zero.';
      }
      final nameKey = task.name.trim().toLowerCase();
      if (lowerNames.contains(nameKey)) {
        return 'Task names must be unique.';
      }
      lowerNames.add(nameKey);

      if (task.dependencies.contains(task.id)) {
        return 'Task "${task.name}" cannot depend on itself.';
      }
      final dependencySet = <String>{};
      for (final dep in task.dependencies) {
        if (!ids.contains(dep)) {
          return 'Task "${task.name}" has a dependency that does not exist.';
        }
        if (dependencySet.contains(dep)) {
          return 'Task "${task.name}" has duplicate dependencies.';
        }
        dependencySet.add(dep);
      }
    }

    if (_hasCycle(tasks)) {
      return 'Circular dependencies are not allowed.';
    }

    return null;
  }

  static bool _hasCycle(List<CPMTask> tasks) {
    final taskMap = {for (final task in tasks) task.id: task};
    final visited = <String>{};
    final stack = <String>{};

    bool visit(String id) {
      if (stack.contains(id)) return true;
      if (visited.contains(id)) return false;
      visited.add(id);
      stack.add(id);
      for (final dep in taskMap[id]!.dependencies) {
        if (visit(dep)) return true;
      }
      stack.remove(id);
      return false;
    }

    for (final task in tasks) {
      if (!visited.contains(task.id) && visit(task.id)) return true;
    }
    return false;
  }

  static List<CPMTask>? _topologicalSort(List<CPMTask> tasks) {
    final inDegree = <String, int>{};
    final successors = <String, List<String>>{};
    for (final task in tasks) {
      inDegree[task.id] = task.dependencies.length;
      successors[task.id] = [];
    }
    for (final task in tasks) {
      for (final dep in task.dependencies) {
        successors[dep]!.add(task.id);
      }
    }

    final queue = tasks
        .where((task) => inDegree[task.id] == 0)
        .map((task) => task.id)
        .toList();
    final result = <CPMTask>[];

    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      final task = tasks.firstWhere((e) => e.id == id);
      result.add(task);
      for (final nextId in successors[id]!) {
        inDegree[nextId] = inDegree[nextId]! - 1;
        if (inDegree[nextId] == 0) queue.add(nextId);
      }
    }

    if (result.length != tasks.length) return null;
    return result;
  }

  static void _forwardPass(
      List<CPMTask> order, Map<String, CPMTask> taskMap) {
    for (final task in order) {
      final preds = task.dependencies.map((id) => taskMap[id]!).toList();
      task.es = preds.isEmpty
          ? 0.0
          : preds.map((p) => p.ef).reduce((a, b) => a > b ? a : b);
      task.ef = task.es + task.durationDays;
      taskMap[task.id] = task;
    }
  }

  static void _backwardPass(
    List<CPMTask> order,
    Map<String, CPMTask> taskMap,
    double projectDuration,
  ) {
    final successors = <String, List<CPMTask>>{};
    for (final task in order) successors[task.id] = [];
    for (final task in order) {
      for (final depId in task.dependencies) {
        successors[depId]!.add(task);
      }
    }

    for (final task in order.reversed) {
      final t = taskMap[task.id]!;
      if (successors[task.id]!.isEmpty) {
        t.lf = projectDuration;
      } else {
        t.lf = successors[task.id]!
            .map((child) => taskMap[child.id]!.ls)
            .reduce((a, b) => a < b ? a : b);
      }
      t.ls = t.lf - t.durationDays;
      t.slack = t.ls - t.es;
      t.isCritical = t.slack.abs() < 1e-9;
      taskMap[task.id] = t;
    }
  }

  static List<CPMTask> _traceCriticalPath(List<CPMTask> tasks) {
    final critical = tasks.where((task) => task.isCritical).toList();
    critical.sort((a, b) => a.es.compareTo(b.es));
    return critical;
  }
}
