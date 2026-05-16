import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'cpm_scheduler.dart';

void main() {
  runApp(const MyApp());
}

// ─────────────────────────────────────────────────────────────────
// Theme
// ─────────────────────────────────────────────────────────────────

class _AppColors {
  static const critical = Color(0xFFD94040);
  static const criticalLight = Color(0xFFFDF2F2);
  static const criticalBorder = Color(0xFFF5A0A0);
  static const flexible = Color(0xFF1A8C65);
  static const flexibleLight = Color(0xFFEEF9F5);
  static const flexibleBorder = Color(0xFF52C49A);
  static const accent = Color(0xFF2B6CB0);
  static const accentLight = Color(0xFFEBF4FF);
  static const amber = Color(0xFFA05D0A);
  static const amberLight = Color(0xFFFEF5E7);
  static const surfaceAlt = Color(0xFFF8F7F5);
  static const border = Color(0xFFE4E2DC);
  static const textPrimary = Color(0xFF1A1A18);
  static const textSecondary = Color(0xFF6B6A65);
  static const textTertiary = Color(0xFF9D9C98);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CPM Project Scheduler',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _AppColors.accent,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'SF Pro Display',
        scaffoldBackgroundColor: _AppColors.surfaceAlt,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: _AppColors.textPrimary,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontFamily: 'SF Pro Display',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: _AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: _AppColors.border, width: 0.5),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _AppColors.surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _AppColors.border, width: 0.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _AppColors.border, width: 0.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _AppColors.accent, width: 1.5),
          ),
          labelStyle: const TextStyle(
            color: _AppColors.textSecondary,
            fontSize: 13,
          ),
          hintStyle: const TextStyle(
            color: _AppColors.textTertiary,
            fontSize: 14,
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: _AppColors.surfaceAlt,
          selectedColor: _AppColors.accentLight,
          labelStyle: const TextStyle(fontSize: 13),
          side: const BorderSide(color: _AppColors.border, width: 0.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _AppColors.accent,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: _AppColors.accent,
            textStyle: const TextStyle(fontSize: 14),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: _AppColors.border,
          thickness: 0.5,
          space: 0,
        ),
      ),
      home: const ProjectSchedulerPage(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Main page
// ─────────────────────────────────────────────────────────────────

class ProjectSchedulerPage extends StatefulWidget {
  const ProjectSchedulerPage({super.key});

  @override
  State<ProjectSchedulerPage> createState() => _ProjectSchedulerPageState();
}

class _ProjectSchedulerPageState extends State<ProjectSchedulerPage>
    with SingleTickerProviderStateMixin {
  // ── input state ──────────────────────────────────────────────
  final _nameCtrl = TextEditingController();
  final _durCtrl = TextEditingController();
  DurationUnit _unit = DurationUnit.days;
  final Set<String> _selectedDeps = {};

  // ── task data ────────────────────────────────────────────────
  final List<CPMTask> _tasks = [];
  CPMScheduleResult? _result;
  String _validationMsg = '';

  // ── tabs ─────────────────────────────────────────────────────
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  // ── helpers ──────────────────────────────────────────────────

  String _newId() =>
      DateTime.now().microsecondsSinceEpoch.toString() +
      Random().nextInt(9999).toString();

  double? _parseDuration(String raw) {
    final v = double.tryParse(raw.trim());
    if (v == null || v <= 0) return null;
    return _unit.toDays(v);
  }

  void _recompute() {
    // Run compute in background to avoid blocking UI
    Future.microtask(() {
      final r = CPMScheduler.compute(_tasks);
      if (mounted) {
        setState(() {
          _result = r;
          _validationMsg = r.validationError ?? '';
        });
      }
    });
  }

  // ── task operations ──────────────────────────────────────────

  void _addTask() {
    final name = _nameCtrl.text.trim();
    final durationDays = _parseDuration(_durCtrl.text);

    if (name.isEmpty) {
      setState(() => _validationMsg = 'Task name is required.');
      return;
    }
    if (durationDays == null) {
      setState(
        () => _validationMsg =
            'Enter a valid duration greater than 0 in ${_unit.label}.',
      );
      return;
    }
    if (_tasks.any((t) => t.name.toLowerCase() == name.toLowerCase())) {
      setState(() => _validationMsg = 'Task name must be unique.');
      return;
    }

    final task = CPMTask(
      id: _newId(),
      name: name,
      durationDays: durationDays,
      dependencies: _selectedDeps.toList(),
      inputUnit: _unit,
    );

    setState(() {
      _tasks.add(task);
      _nameCtrl.clear();
      _durCtrl.clear();
      _selectedDeps.clear();
      _validationMsg = '';
    });

    if (_result != null) _recompute();
  }

  void _deleteTask(String id) {
    setState(() {
      _tasks.removeWhere((t) => t.id == id);
      for (final t in _tasks) {
        t.dependencies.remove(id);
      }
    });
    if (_result != null) _recompute();
  }

  void _openEditDialog(CPMTask task) {
    // Show edit bottom sheet
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EditTaskSheet(
        task: task,
        unit: _unit,
        allTasks: _tasks,
        onSave: (newName, newDurationDays, newInputUnit, newDeps) {
          setState(() {
            final index = _tasks.indexWhere((t) => t.id == task.id);
            if (index != -1) {
              _tasks[index].name = newName;
              _tasks[index].durationDays = newDurationDays;
              _tasks[index].inputUnit = newInputUnit;
              _tasks[index].dependencies = newDeps;
            }
            _validationMsg = '';
          });
          _recompute();
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.surfaceAlt,
      appBar: AppBar(
        title: const Text('CPM Project Scheduler'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: _AppColors.border),
        ),
        actions: [
          if (_tasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextButton.icon(
                icon: const Icon(Icons.calculate_outlined, size: 18),
                label: const Text('Compute'),
                onPressed: _recompute,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── input card ──────────────────────────────────────
          _buildInputCard(),

          // ── result area ─────────────────────────────────────
          if (_result != null && _result!.validationError == null)
            _buildResultSummary(),

          // ── task list / tabs ─────────────────────────────────
          Expanded(
            child: _result != null && _result!.validationError == null
                ? _buildTabbedResults()
                : _buildTaskListOnly(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Input card
  // ─────────────────────────────────────────────────────────────

  Widget _buildInputCard() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Duration unit selector
          _buildUnitSelector(),
          const SizedBox(height: 12),

          // Name + duration row
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Task name',
                    prefixIcon: Icon(
                      Icons.label_outline,
                      size: 18,
                      color: _AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _durCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                  ],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addTask(),
                  decoration: InputDecoration(
                    hintText: 'Duration',
                    suffixText: _unit.label,
                    suffixStyle: const TextStyle(
                      color: _AppColors.textSecondary,
                      fontSize: 12,
                    ),
                    prefixIcon: const Icon(
                      Icons.timer_outlined,
                      size: 18,
                      color: _AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Dependency picker
          if (_tasks.isNotEmpty) _buildDependencyPicker(),

          // Validation message
          if (_validationMsg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 15,
                    color: _AppColors.critical,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _validationMsg,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _AppColors.critical,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Add button
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 14),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add task'),
                onPressed: _addTask,
              ),
            ),
          ),

          const Divider(),
        ],
      ),
    );
  }

  Widget _buildUnitSelector() {
    return Row(
      children: [
        const Text(
          'New task unit:',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 10),
        ...DurationUnit.values.map((u) {
          final selected = _unit == u;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => setState(() => _unit = u),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected ? _AppColors.accentLight : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? _AppColors.accent : _AppColors.border,
                    width: selected ? 1.5 : 0.5,
                  ),
                ),
                child: Text(
                  u.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: selected
                        ? _AppColors.accent
                        : _AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDependencyPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dependencies (optional)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _tasks.map((task) {
            final selected = _selectedDeps.contains(task.id);
            return FilterChip(
              label: Text(task.name),
              selected: selected,
              selectedColor: _AppColors.accentLight,
              checkmarkColor: _AppColors.accent,
              labelStyle: TextStyle(
                fontSize: 12,
                color: selected ? _AppColors.accent : _AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
              onSelected: (_) => setState(() {
                if (selected) {
                  _selectedDeps.remove(task.id);
                } else {
                  _selectedDeps.add(task.id);
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Result summary bar
  // ─────────────────────────────────────────────────────────────

  Widget _buildResultSummary() {
    final r = _result!;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SummaryChip(
                icon: Icons.schedule,
                label: 'Duration',
                value: _unit.formatDays(r.projectDurationDays),
                color: _AppColors.accent,
              ),
              const SizedBox(width: 10),
              _SummaryChip(
                icon: Icons.warning_amber_rounded,
                label: 'Critical tasks',
                value: '${r.criticalPath.length}',
                color: _AppColors.critical,
              ),
              const SizedBox(width: 10),
              _SummaryChip(
                icon: Icons.check_circle_outline,
                label: 'Flexible',
                value: '${r.tasks.length - r.criticalPath.length}',
                color: _AppColors.flexible,
              ),
            ],
          ),
          if (r.criticalPath.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _AppColors.criticalLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _AppColors.criticalBorder,
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.alt_route,
                    size: 14,
                    color: _AppColors.critical,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Critical path: ${r.criticalPath.map((t) => t.name).join(' → ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _AppColors.critical,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Tabbed results
  // ─────────────────────────────────────────────────────────────

  Widget _buildTabbedResults() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabCtrl,
            labelColor: _AppColors.accent,
            unselectedLabelColor: _AppColors.textSecondary,
            indicatorColor: _AppColors.accent,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 13),
            tabs: const [
              Tab(
                icon: Icon(Icons.view_timeline_outlined, size: 18),
                text: 'Gantt',
              ),
              Tab(
                icon: Icon(Icons.table_chart_outlined, size: 18),
                text: 'CPM Table',
              ),
              Tab(icon: Icon(Icons.tune_outlined, size: 18), text: 'Slack'),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [_buildGanttTab(), _buildCPMTableTab(), _buildSlackTab()],
          ),
        ),
      ],
    );
  }

  // ── task list (no results yet) ───────────────────────────────

  Widget _buildTaskListOnly() {
    if (_tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.playlist_add, size: 48, color: _AppColors.textTertiary),
            const SizedBox(height: 12),
            const Text(
              'Add your first task above',
              style: TextStyle(fontSize: 15, color: _AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _buildTaskCards(_tasks),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.calculate_outlined, size: 18),
            label: const Text('Compute CPM schedule'),
            onPressed: _recompute,
            style: OutlinedButton.styleFrom(
              foregroundColor: _AppColors.accent,
              side: const BorderSide(color: _AppColors.accent, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Gantt tab
  // ─────────────────────────────────────────────────────────────

  Widget _buildGanttTab() {
    final r = _result!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTaskCards(r.tasks),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Timeline',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _AppColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _GanttChart(
                    tasks: r.tasks,
                    projectDurationDays: r.projectDurationDays,
                    unit: _unit,
                  ),
                  const SizedBox(height: 12),
                  _buildGanttLegend(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGanttLegend() {
    return Row(
      children: [
        _LegendDot(color: _AppColors.critical, label: 'Critical (slack = 0)'),
        const SizedBox(width: 16),
        _LegendDot(color: _AppColors.flexible, label: 'Flexible'),
        const SizedBox(width: 16),
        _LegendDot(
          color: _AppColors.flexibleBorder.withAlpha(100),
          label: 'Slack window',
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // CPM Table tab
  // ─────────────────────────────────────────────────────────────

  Widget _buildCPMTableTab() {
    final r = _result!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 40,
            dataRowMinHeight: 44,
            dataRowMaxHeight: 56,
            columnSpacing: 20,
            headingTextStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _AppColors.textSecondary,
              letterSpacing: 0.4,
            ),
            columns: [
              const DataColumn(label: Text('TASK')),
              DataColumn(label: Text('DUR (${_unit.label})')),
              const DataColumn(label: Text('ES')),
              const DataColumn(label: Text('EF')),
              const DataColumn(label: Text('LS')),
              const DataColumn(label: Text('LF')),
              const DataColumn(label: Text('SLACK')),
              const DataColumn(label: Text('STATUS')),
            ],
            rows: r.tasks.map((task) {
              final isC = task.isCritical;
              return DataRow(
                color: WidgetStateProperty.resolveWith<Color?>((states) {
                  return isC ? _AppColors.criticalLight : null;
                }),
                cells: [
                  DataCell(
                    Text(
                      task.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isC
                            ? _AppColors.critical
                            : _AppColors.textPrimary,
                      ),
                    ),
                  ),
                  DataCell(Text(task.durationDisplay)),
                  DataCell(Text(_fmt(task.es))),
                  DataCell(Text(_fmt(task.ef))),
                  DataCell(Text(_fmt(task.ls))),
                  DataCell(Text(_fmt(task.lf))),
                  DataCell(
                    Text(
                      task.formatInUnit(task.slack, decimals: 1),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isC ? _AppColors.critical : _AppColors.flexible,
                      ),
                    ),
                  ),
                  DataCell(_StatusBadge(isCritical: isC)),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  String _fmt(double v) => v.toStringAsFixed(1);

  // ─────────────────────────────────────────────────────────────
  // Slack tab
  // ─────────────────────────────────────────────────────────────

  Widget _buildSlackTab() {
    final r = _result!;
    final sorted = List<CPMTask>.from(r.tasks)
      ..sort((a, b) => a.slack.compareTo(b.slack));
    final maxSlack = sorted.isEmpty
        ? 1.0
        : sorted.map((t) => t.slack).reduce(max);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'Sorted by urgency — most constrained first',
            style: TextStyle(fontSize: 12, color: _AppColors.textSecondary),
          ),
        ),
        ...sorted.map((task) {
          final isC = task.isCritical;
          final pct = maxSlack > 0 ? (task.slack / maxSlack) : 0.0;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _AppColors.textPrimary,
                          ),
                        ),
                      ),
                      _StatusBadge(isCritical: isC),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: isC ? 1.0 : pct.toDouble(),
                      minHeight: 7,
                      backgroundColor: _AppColors.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isC ? _AppColors.critical : _AppColors.flexible,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        isC
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        size: 14,
                        color: isC ? _AppColors.critical : _AppColors.flexible,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isC
                              ? 'No slack — any delay extends the project'
                              : 'Can start up to ${task.formatInUnit(task.slack, decimals: 1)} late without delaying the project',
                          style: TextStyle(
                            fontSize: 12,
                            color: isC
                                ? _AppColors.critical
                                : _AppColors.flexible,
                          ),
                        ),
                      ),
                      Text(
                        isC
                            ? '0 slack'
                            : '+${task.formatInUnit(task.slack, decimals: 1)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isC
                              ? _AppColors.critical
                              : _AppColors.flexible,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Task cards (shared between gantt + plain list)
  // ─────────────────────────────────────────────────────────────

  Widget _buildTaskCards(List<CPMTask> displayTasks) {
    if (displayTasks.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Column(
        children: displayTasks.asMap().entries.map((entry) {
          final i = entry.key;
          final task = entry.value;
          final isC = task.isCritical;
          final depNames = task.dependencies
              .map(
                (id) => _tasks
                    .firstWhere(
                      (t) => t.id == id,
                      orElse: () => CPMTask(id: '', name: '?', durationDays: 1),
                    )
                    .name,
              )
              .join(', ');

          return Column(
            children: [
              if (i > 0) const Divider(),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isC ? _AppColors.critical : _AppColors.textTertiary,
                  ),
                ),
                title: Row(
                  children: [
                    Text(
                      task.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isC
                            ? _AppColors.critical
                            : _AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isC) _StatusBadge(isCritical: true),
                    if (!isC && _result != null)
                      _StatusBadge(isCritical: false),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${_unit.formatDays(task.durationDays, decimals: 1)}'
                    '${depNames.isEmpty ? '' : ' · Deps: $depNames'}'
                    '${_result != null ? ' · Slack: ${task.formatInUnit(task.slack, decimals: 1)}' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _AppColors.textSecondary,
                    ),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: _AppColors.textSecondary,
                      ),
                      tooltip: 'Edit task',
                      onPressed: () => _openEditDialog(task),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: _AppColors.critical,
                      ),
                      tooltip: 'Delete task',
                      onPressed: () => _deleteTask(task.id),
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Edit task bottom sheet
// ─────────────────────────────────────────────────────────────────

class _EditTaskSheet extends StatefulWidget {
  const _EditTaskSheet({
    required this.task,
    required this.unit,
    required this.allTasks,
    required this.onSave,
  });

  final CPMTask task;
  final DurationUnit unit;
  final List<CPMTask> allTasks;
  final void Function(
    String name,
    double durationDays,
    DurationUnit inputUnit,
    List<String> deps,
  )
  onSave;

  @override
  State<_EditTaskSheet> createState() => _EditTaskSheetState();
}

class _EditTaskSheetState extends State<_EditTaskSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _durCtrl;
  late final Set<String> _deps;
  late DurationUnit _editUnit;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.task.name);
    _editUnit = widget.task.inputUnit;
    final displayed = _editUnit.fromDays(widget.task.durationDays);
    _durCtrl = TextEditingController(
      text: displayed.toStringAsFixed(
        displayed == displayed.roundToDouble() ? 0 : 1,
      ),
    );
    _deps = Set<String>.from(widget.task.dependencies);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final others = widget.allTasks
        .where((t) => t.id != widget.task.id)
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: _AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Title
          const Text(
            'Edit task',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),

          // Delay impact note
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _AppColors.amberLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.bolt, size: 14, color: _AppColors.amber),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Changing duration instantly recomputes the critical path and project timeline.',
                    style: TextStyle(fontSize: 12, color: _AppColors.amber),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Task name'),
          ),
          const SizedBox(height: 12),

          // Unit selector for this task
          Row(
            children: [
              const Text(
                'Unit:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              ...DurationUnit.values.map((u) {
                final selected = _editUnit == u;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        // Convert current field value to new unit
                        final current = double.tryParse(_durCtrl.text.trim());
                        if (current != null && current > 0) {
                          final inDays = _editUnit.toDays(current);
                          final inNew = u.fromDays(inDays);
                          _durCtrl.text = inNew.toStringAsFixed(
                            inNew == inNew.roundToDouble() ? 0 : 2,
                          );
                        }
                        _editUnit = u;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _AppColors.accentLight : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? _AppColors.accent
                              : _AppColors.border,
                          width: selected ? 1.5 : 0.5,
                        ),
                      ),
                      child: Text(
                        u.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? _AppColors.accent
                              : _AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _durCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
            ],
            decoration: InputDecoration(
              labelText: 'Duration',
              suffixText: _editUnit.label,
            ),
          ),
          const SizedBox(height: 14),

          if (others.isNotEmpty) ...[
            const Text(
              'Dependencies',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: others.map((t) {
                final sel = _deps.contains(t.id);
                return FilterChip(
                  label: Text(t.name),
                  selected: sel,
                  selectedColor: _AppColors.accentLight,
                  checkmarkColor: _AppColors.accent,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    color: sel ? _AppColors.accent : _AppColors.textSecondary,
                  ),
                  onSelected: (_) => setState(() {
                    sel ? _deps.remove(t.id) : _deps.add(t.id);
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _error,
                style: const TextStyle(
                  fontSize: 12,
                  color: _AppColors.critical,
                ),
              ),
            ),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: _AppColors.border,
                      width: 0.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: _AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('Save & recompute'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final v = double.tryParse(_durCtrl.text.trim());
    if (name.isEmpty) {
      setState(() => _error = 'Name is required.');
      return;
    }
    if (v == null || v <= 0) {
      setState(() => _error = 'Enter a valid duration > 0.');
      return;
    }
    widget.onSave(name, _editUnit.toDays(v), _editUnit, _deps.toList());
  }
}

// ─────────────────────────────────────────────────────────────────
// Gantt chart widget
// ─────────────────────────────────────────────────────────────────

class _GanttChart extends StatelessWidget {
  const _GanttChart({
    required this.tasks,
    required this.projectDurationDays,
    required this.unit,
  });

  final List<CPMTask> tasks;
  final double projectDurationDays;
  final DurationUnit unit;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty || projectDurationDays <= 0) {
      return const SizedBox.shrink();
    }
    const rowHeight = 36.0;
    const labelWidth = 120.0;
    const barHeight = 22.0;
    const tickCount = 6;

    return LayoutBuilder(
      builder: (context, constraints) {
        final barAreaWidth = constraints.maxWidth - labelWidth;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time axis
            Row(
              children: [
                const SizedBox(width: labelWidth),
                SizedBox(
                  width: barAreaWidth,
                  child: Stack(
                    children: List.generate(tickCount + 1, (i) {
                      final frac = i / tickCount;
                      final days = frac * projectDurationDays;
                      final display = unit.fromDays(days);
                      return Positioned(
                        left: frac * barAreaWidth - 16,
                        child: SizedBox(
                          width: 32,
                          child: Text(
                            display.toStringAsFixed(
                              display == display.roundToDouble() ? 0 : 1,
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: _AppColors.textTertiary,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            // Unit label
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                unit.label,
                style: const TextStyle(
                  fontSize: 10,
                  color: _AppColors.textTertiary,
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Rows
            ...tasks.map((task) {
              final leftFrac = task.es / projectDurationDays;
              final widthFrac = task.durationDays / projectDurationDays;
              final slackFrac =
                  task.es / projectDurationDays +
                  task.durationDays / projectDurationDays;
              final slackWidthFrac = task.slack / projectDurationDays;
              final isC = task.isCritical;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Text(
                        task.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isC
                              ? _AppColors.critical
                              : _AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: rowHeight,
                        child: LayoutBuilder(
                          builder: (ctx, bc) {
                            final w = bc.maxWidth;
                            return Stack(
                              children: [
                                // Background rail
                                Positioned(
                                  top: (rowHeight - barHeight) / 2,
                                  left: 0,
                                  right: 0,
                                  height: barHeight,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _AppColors.surfaceAlt,
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: _AppColors.border,
                                        width: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                // Slack window
                                if (task.slack > 0)
                                  Positioned(
                                    top: (rowHeight - barHeight) / 2,
                                    left: slackFrac * w,
                                    width: (slackWidthFrac * w).clamp(
                                      0.0,
                                      w - slackFrac * w,
                                    ),
                                    height: barHeight,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _AppColors.flexibleBorder
                                            .withAlpha(60),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                // Main bar
                                Positioned(
                                  top: (rowHeight - barHeight) / 2,
                                  left: leftFrac * w,
                                  width: (widthFrac * w).clamp(
                                    4.0,
                                    w - leftFrac * w,
                                  ),
                                  height: barHeight,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isC
                                          ? _AppColors.critical
                                          : _AppColors.flexible,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    alignment: Alignment.center,
                                    child: widthFrac > 0.1
                                        ? Text(
                                            task.durationDisplay,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────
// Small reusable widgets
// ─────────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isCritical});
  final bool isCritical;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isCritical ? _AppColors.criticalLight : _AppColors.flexibleLight,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: isCritical
              ? _AppColors.criticalBorder
              : _AppColors.flexibleBorder,
          width: 0.5,
        ),
      ),
      child: Text(
        isCritical ? 'Critical' : 'Flexible',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isCritical ? _AppColors.critical : _AppColors.flexible,
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(60), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: _AppColors.textSecondary),
        ),
      ],
    );
  }
}
