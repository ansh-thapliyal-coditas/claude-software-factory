import { Component, inject, signal } from '@angular/core';
import { NonNullableFormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router } from '@angular/router';

import { TASK_STATUSES, TaskStatus } from './task.model';
import { TaskService } from './task.service';

@Component({
  selector: 'app-task-form',
  imports: [ReactiveFormsModule],
  templateUrl: './task-form.html',
})
export class TaskForm {
  private readonly fb = inject(NonNullableFormBuilder);
  private readonly taskService = inject(TaskService);
  private readonly router = inject(Router);

  protected readonly statuses = TASK_STATUSES;
  protected readonly saving = signal(false);

  readonly form = this.fb.group({
    title: ['', [Validators.required, Validators.maxLength(200)]],
    description: ['', [Validators.maxLength(2000)]],
    status: this.fb.control<TaskStatus>('TODO', Validators.required),
    dueDate: [''],
  });

  submit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const value = this.form.getRawValue();
    this.saving.set(true);
    this.taskService
      .create({
        title: value.title.trim(),
        description: value.description || null,
        status: value.status,
        dueDate: value.dueDate || null,
      })
      .subscribe({
        next: () => {
          this.saving.set(false);
          void this.router.navigate(['/tasks']);
        },
        error: () => this.saving.set(false),
      });
  }
}
