import { Component, inject } from '@angular/core';
import { RouterLink, RouterOutlet } from '@angular/router';

import { AuthService } from './core/auth/auth.service';
import { NotificationService } from './core/notification/notification.service';

@Component({
  selector: 'app-root',
  imports: [RouterOutlet, RouterLink],
  templateUrl: './app.html',
  styleUrl: './app.css',
})
export class App {
  protected readonly auth = inject(AuthService);
  protected readonly notifications = inject(NotificationService);

  /** Demo only: signs in with dummy, in-memory admin credentials. */
  protected signInAsDemoAdmin(): void {
    this.auth.login('demo-admin', 'demo-password', ['USER', 'ADMIN']);
  }

  protected signOut(): void {
    this.auth.logout();
  }
}
