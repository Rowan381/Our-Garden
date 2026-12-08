import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/home_page_ui_models.dart';

/// Today's tasks: plain heading, soft rows, empty state, "View all" pill.
class TasksSection extends StatefulWidget {
  final List<TaskItemModel> tasks;
  final Function(String taskId, bool value) onTaskToggle;
  final VoidCallback onViewMoreTap;

  const TasksSection({
    super.key,
    required this.tasks,
    required this.onTaskToggle,
    required this.onViewMoreTap,
  });

  @override
  State<TasksSection> createState() => _TasksSectionState();
}

class _TasksSectionState extends State<TasksSection> {
  final Map<String, bool> _taskStates = {};

  @override
  void initState() {
    super.initState();
    _syncStates();
  }

  @override
  void didUpdateWidget(covariant TasksSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncStates();
  }

  void _syncStates() {
    for (final task in widget.tasks) {
      _taskStates.putIfAbsent(task.id, () => task.isCompleted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final blue = theme.secondary;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 461.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 24.0, 16.0, 32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Today's Tasks",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w600,
                  color: theme.primaryText,
                ),
              ),
              const SizedBox(height: 16.0),
              if (widget.tasks.isEmpty)
                _buildEmptyState(theme, blue)
              else
                ...widget.tasks.map((t) => _buildTaskRow(t, theme, blue)),
              const SizedBox(height: 14.0),
              TextButton(
                onPressed: widget.onViewMoreTap,
                style: TextButton.styleFrom(
                  foregroundColor: blue,
                  backgroundColor: blue.withOpacity(0.10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 10.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                ),
                child: Text(
                  'View all tasks',
                  style: GoogleFonts.inter(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(FlutterFlowTheme theme, Color blue) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64.0,
          height: 64.0,
          decoration: BoxDecoration(
            color: blue.withOpacity(0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_circle_outline, size: 30.0, color: blue),
        ),
        const SizedBox(height: 14.0),
        Text(
          'All caught up',
          style: GoogleFonts.inter(
            fontSize: 17.0,
            fontWeight: FontWeight.w600,
            color: theme.primaryText,
          ),
        ),
        const SizedBox(height: 4.0),
        Text(
          'Tasks for your gardens and plants will show up here.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14.0, color: theme.secondaryText),
        ),
      ],
    );
  }

  Widget _buildTaskRow(TaskItemModel task, FlutterFlowTheme theme, Color blue) {
    final done = _taskStates[task.id] ?? task.isCompleted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Material(
        color: blue.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(12.0),
          onTap: () => _toggle(task, !done),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
            child: Row(
              children: [
                Checkbox(
                  value: done,
                  onChanged: (v) {
                    if (v != null) _toggle(task, v);
                  },
                  activeColor: blue,
                  checkColor: Colors.white,
                  side: BorderSide(width: 1.5, color: theme.secondaryText),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                ),
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 15.0,
                      color: done ? theme.secondaryText : theme.primaryText,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10.0),
                  child: Icon(
                    task.type == 'garden'
                        ? Icons.grid_view_rounded
                        : Icons.eco_outlined,
                    size: 18.0,
                    color: theme.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggle(TaskItemModel task, bool value) {
    setState(() => _taskStates[task.id] = value);
    widget.onTaskToggle(task.id, value);
  }
}