import { HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';

import { AuthService } from './auth.service';

/** Adds the in-memory Authorization header to requests targeting the backend API. */
export const authInterceptor: HttpInterceptorFn = (req, next) => {
  const authorization = inject(AuthService).authorizationHeader();
  if (!authorization || !req.url.startsWith('/api')) {
    return next(req);
  }
  return next(req.clone({ setHeaders: { Authorization: authorization } }));
};
