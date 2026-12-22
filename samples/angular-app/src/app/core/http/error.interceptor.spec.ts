import { HttpClient, HttpErrorResponse, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { NotificationService } from '../notification/notification.service';
import { errorInterceptor } from './error.interceptor';

describe('errorInterceptor', () => {
  let http: HttpClient;
  let controller: HttpTestingController;
  let notifications: NotificationService;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(withInterceptors([errorInterceptor])),
        provideHttpClientTesting(),
      ],
    });
    http = TestBed.inject(HttpClient);
    controller = TestBed.inject(HttpTestingController);
    notifications = TestBed.inject(NotificationService);
  });

  afterEach(() => controller.verify());

  function failWith(body: object | null, status: number, statusText: string): unknown {
    let received: unknown;
    http.get('/api/books').subscribe({ error: (e: unknown) => (received = e) });
    controller.expectOne('/api/books').flush(body, { status, statusText });
    return received;
  }

  it('uses the problem detail for client errors and re-throws', () => {
    const error = failWith(
      { title: 'Bad Request', status: 400, detail: 'ISBN already exists' },
      400,
      'Bad Request',
    );

    expect(error).toBeInstanceOf(HttpErrorResponse);
    expect(notifications.notification()).toEqual({
      kind: 'error',
      message: 'ISBN already exists',
    });
  });

  it('falls back to the problem title when detail is missing', () => {
    failWith({ title: 'Conflict', status: 409 }, 409, 'Conflict');
    expect(notifications.notification()?.message).toBe('Conflict');
  });

  it('hides server error internals behind a generic message', () => {
    failWith({ title: 'Internal Server Error', status: 500, detail: 'NullPointerException' }, 500, 'Server Error');
    expect(notifications.notification()?.message).toBe(
      'Something went wrong on our side. Please try again later.',
    );
  });

  it('maps 404 to a not-found message', () => {
    failWith(null, 404, 'Not Found');
    expect(notifications.notification()?.message).toBe('The requested item was not found.');
  });

  it('reports network failures', () => {
    http.get('/api/books').subscribe({ error: () => undefined });
    controller.expectOne('/api/books').error(new ProgressEvent('error'), { status: 0 });
    expect(notifications.notification()?.message).toContain('Cannot reach the server');
  });

  it('does not notify on success', () => {
    http.get('/api/books').subscribe();
    controller.expectOne('/api/books').flush({});
    expect(notifications.notification()).toBeNull();
  });
});
