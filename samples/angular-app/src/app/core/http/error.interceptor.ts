import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, throwError } from 'rxjs';

import { NotificationService } from '../notification/notification.service';
import { isProblemDetail } from './problem-detail';

/** Converts an HTTP error into a short, user-friendly message. */
export function toUserMessage(error: HttpErrorResponse): string {
  if (error.status === 0) {
    return 'Cannot reach the server. Please check your connection and try again.';
  }
  if (error.status === 401) {
    return 'Please sign in to continue.';
  }
  if (error.status === 403) {
    return 'You are not allowed to perform this action.';
  }
  if (error.status === 404) {
    return 'The requested item was not found.';
  }
  if (error.status >= 500) {
    return 'Something went wrong on our side. Please try again later.';
  }
  if (isProblemDetail(error.error)) {
    return error.error.detail ?? error.error.title ?? 'The request could not be completed.';
  }
  return 'The request could not be completed.';
}

/** Publishes a user-friendly notification for failed HTTP calls and re-throws the error. */
export const errorInterceptor: HttpInterceptorFn = (req, next) => {
  const notifications = inject(NotificationService);
  return next(req).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse) {
        notifications.error(toUserMessage(error));
      }
      return throwError(() => error);
    }),
  );
};
