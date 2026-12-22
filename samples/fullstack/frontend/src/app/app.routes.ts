import { Routes } from '@angular/router';

export const routes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'tasks' },
  { path: 'tasks', loadComponent: () => import('./tasks/task-list').then((m) => m.TaskList) },
  { path: 'tasks/new', loadComponent: () => import('./tasks/task-form').then((m) => m.TaskForm) },
  { path: '**', redirectTo: 'tasks' },
];
