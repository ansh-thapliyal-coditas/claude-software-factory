import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';

import { NotificationService } from '../notification/notification.service';
import { AuthService } from './auth.service';

/** Allows navigation only for administrators; otherwise redirects to the book list. */
export const adminGuard: CanActivateFn = () => {
  if (inject(AuthService).isAdmin()) {
    return true;
  }
  inject(NotificationService).error('You need administrator rights to do that.');
  return inject(Router).createUrlTree(['/books']);
};
