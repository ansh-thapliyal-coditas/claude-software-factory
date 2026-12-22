import { TestBed } from '@angular/core/testing';
import {
  ActivatedRouteSnapshot,
  GuardResult,
  MaybeAsync,
  Router,
  RouterStateSnapshot,
  UrlTree,
  provideRouter,
} from '@angular/router';

import { NotificationService } from '../notification/notification.service';
import { adminGuard } from './admin.guard';
import { AuthService } from './auth.service';

describe('adminGuard', () => {
  let auth: AuthService;

  const runGuard = (): MaybeAsync<GuardResult> =>
    TestBed.runInInjectionContext(() =>
      adminGuard({} as ActivatedRouteSnapshot, {} as RouterStateSnapshot),
    );

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideRouter([])] });
    auth = TestBed.inject(AuthService);
  });

  it('allows administrators', () => {
    auth.login('admin', 'secret', ['USER', 'ADMIN']);
    expect(runGuard()).toBe(true);
  });

  it('redirects regular users to /books and notifies them', () => {
    auth.login('reader', 'secret', ['USER']);

    const result = runGuard();

    expect(result).toBeInstanceOf(UrlTree);
    expect(TestBed.inject(Router).serializeUrl(result as UrlTree)).toBe('/books');
    expect(TestBed.inject(NotificationService).notification()?.kind).toBe('error');
  });

  it('redirects anonymous users', () => {
    const result = runGuard();
    expect(TestBed.inject(Router).serializeUrl(result as UrlTree)).toBe('/books');
  });
});
