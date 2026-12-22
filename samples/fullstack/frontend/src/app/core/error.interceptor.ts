import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, throwError } from 'rxjs';

import { ErrorState } from './error-state';

export const errorInterceptor: HttpInterceptorFn = (req, next) => {
  const errors = inject(ErrorState);
  return next(req).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse) {
        const detail = (error.error as { detail?: string } | null)?.detail;
        errors.set(detail ?? (error.status === 0 ? 'Cannot reach the server' : error.message));
      }
      return throwError(() => error);
    }),
  );
};
