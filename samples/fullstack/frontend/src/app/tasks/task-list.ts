import { Component, OnInit, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';

import { TASK_STATUSES, Task, TaskStatus } from './task.model';
import { TaskService } from './task.service';

@Component({
  selector: 'app-task-list',
  imports: [RouterLink],
  templateUrl: './task-list.html',
})
export class TaskList implements OnInit {
  private readonly taskService = inject(TaskService);

  protected readonly statuses = TASK_STATUSES;
  protected readonly tasks = signal<Task[]>([]);
  protected readonly loading = signal(false);
  protected readonly statusFilter = signal<TaskStatus | null>(null);

  ngOnInit(): void {
    this.load();
  }

  protected onFilterChange(value: string): void {
    this.statusFilter.set(value ? (value as TaskStatus) : null);
    this.load();
  }

  protected remove(task: Task): void {
    this.taskService.delete(task.id).subscribe(() => this.load());
  }

  private load(): void {
    this.loading.set(true);
    this.taskService.list(this.statusFilter()).subscribe({
      next: (tasks) => {
        this.tasks.set(tasks);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }
}
