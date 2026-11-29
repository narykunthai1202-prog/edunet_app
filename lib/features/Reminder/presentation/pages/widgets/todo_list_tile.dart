import 'package:flutter/material.dart';

import '../models/todo_item.dart';

/// A full-size row for one task, used on DayTodosScreen (as opposed to
/// the tiny TodoChip used inside the month grid). Tap the checkbox to
/// mark done, tap the row to edit, swipe to delete.
class TodoListTile extends StatelessWidget {
  final TodoItem todo;
  final VoidCallback onToggleDone;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const TodoListTile({
    super.key,
    required this.todo,
    required this.onToggleDone,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final completedSubTasks = todo.subTasks.where((s) => s.done).length;
    final totalSubTasks = todo.subTasks.length;

    return Dismissible(
      key: ValueKey(todo.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red.shade400,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Material(
        color: colors.surfaceContainerHighest,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Color bar
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: todo.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),

                // Checkbox
                Checkbox(
                  value: todo.done,
                  activeColor: todo.color,
                  onChanged: (_) => onToggleDone(),
                ),

                // Emoji / Icon if available
                if (todo.icon != null && todo.icon!.isNotEmpty) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: todo.color.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      todo.icon!,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        todo.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          decoration: todo.done
                              ? TextDecoration.lineThrough
                              : null,
                          color: todo.done
                              ? colors.onSurfaceVariant
                              : colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Metadata badges: time / timeOfDay / duration / subtasks
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (todo.time != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  todo.time!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          if (todo.timeOfDay != null &&
                              todo.timeOfDay!.isNotEmpty)
                            Text(
                              todo.timeOfDay!,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          if (todo.duration != null &&
                              todo.duration!.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timelapse_rounded,
                                  size: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  todo.duration!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          if (totalSubTasks > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.checklist_rounded,
                                  size: 13,
                                  color: completedSubTasks == totalSubTasks
                                      ? colors.primary
                                      : colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '$completedSubTasks/$totalSubTasks sub-tasks',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: completedSubTasks == totalSubTasks
                                        ? colors.primary
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
