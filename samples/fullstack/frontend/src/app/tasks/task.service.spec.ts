import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { Task } from './task.model';
import { TaskService } from './task.service';

describe('TaskService', () => {
  let service: TaskService;
  let http: HttpTestingController;

  const task: Task = {
    id: 1,
    title: 'Write tests',
    description: null,
    status: 'TODO',
    dueDate: null,
    createdAt: '2026-01-01T00:00:00Z',
  };

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(TaskService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('lists all tasks without a status param', () => {
    let result: Task[] | undefined;
    service.list().subscribe((tasks) => (result = tasks));

    const req = http.expectOne('/api/tasks');
    expect(req.request.method).toBe('GET');
    expect(req.request.params.has('status')).toBe(false);
    req.flush([task]);

    expect(result).toEqual([task]);
  });

  it('filters tasks by status', () => {
    service.list('DONE').subscribe();

    const req = http.expectOne((r) => r.url === '/api/tasks' && r.params.get('status') === 'DONE');
    req.flush([]);
  });

  it('creates a task', () => {
    const request = { title: 'New', description: null, status: 'TODO' as const, dueDate: null };
    service.create(request).subscribe();

    const req = http.expectOne('/api/tasks');
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual(request);
    req.flush(task);
  });

  it('gets, updates and deletes a task by id', () => {
    service.get(1).subscribe();
    http.expectOne({ method: 'GET', url: '/api/tasks/1' }).flush(task);

    service.update(1, { title: 'x', description: null, status: 'DONE', dueDate: null }).subscribe();
    http.expectOne({ method: 'PUT', url: '/api/tasks/1' }).flush(task);

    service.delete(1).subscribe();
    http.expectOne({ method: 'DELETE', url: '/api/tasks/1' }).flush(null);
  });
});
