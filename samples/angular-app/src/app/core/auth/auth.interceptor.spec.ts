import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { authInterceptor } from './auth.interceptor';
import { AuthService } from './auth.service';

describe('authInterceptor', () => {
  let http: HttpClient;
  let controller: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting(),
      ],
    });
    http = TestBed.inject(HttpClient);
    controller = TestBed.inject(HttpTestingController);
  });

  afterEach(() => controller.verify());

  it('adds the Authorization header when signed in', () => {
    TestBed.inject(AuthService).login('user', 'pass');
    http.get('/api/books').subscribe();
    const req = controller.expectOne('/api/books');
    expect(req.request.headers.get('Authorization')).toBe(`Basic ${btoa('user:pass')}`);
    req.flush({});
  });

  it('sends no Authorization header when anonymous', () => {
    http.get('/api/books').subscribe();
    const req = controller.expectOne('/api/books');
    expect(req.request.headers.has('Authorization')).toBe(false);
    req.flush({});
  });
});
