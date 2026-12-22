import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { TaskForm } from './task-form';
import { TaskService } from './task.service';

describe('TaskForm', () => {
  let fixture: ComponentFixture<TaskForm>;
  let component: TaskForm;
  let taskService: { create: ReturnType<typeof vi.fn> };
  let router: Router;

  beforeEach(async () => {
    taskService = { create: vi.fn() };
    await TestBed.configureTestingModule({
      imports: [TaskForm],
      providers: [provideRouter([]), { provide: TaskService, useValue: taskService }],
    }).compileComponents();

    router = TestBed.inject(Router);
    vi.spyOn(router, 'navigate').mockResolvedValue(true);
    fixture = TestBed.createComponent(TaskForm);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('does not submit when the title is missing', () => {
    component.submit();

    expect(component.form.invalid).toBe(true);
    expect(taskService.create).not.toHaveBeenCalled();
  });

  it('creates a task and navigates to the list', () => {
    taskService.create.mockReturnValue(
      of({ id: 1, title: 'Ship it', description: null, status: 'TODO', dueDate: null, createdAt: '' }),
    );
    component.form.setValue({ title: '  Ship it ', description: '', status: 'TODO', dueDate: '2026-12-31' });

    component.submit();

    expect(taskService.create).toHaveBeenCalledWith({
      title: 'Ship it',
      description: null,
      status: 'TODO',
      dueDate: '2026-12-31',
    });
    expect(router.navigate).toHaveBeenCalledWith(['/tasks']);
  });
});
