import { Injectable, computed, signal } from '@angular/core';

export type Role = 'USER' | 'ADMIN';

interface Session {
  username: string;
  roles: readonly Role[];
  /** Pre-computed Authorization header value. Kept in memory only. */
  authorization: string;
}

/**
 * Minimal in-memory authentication state.
 * Credentials are never written to localStorage/sessionStorage; a page reload signs the user out.
 */
@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly session = signal<Session | null>(null);

  readonly isAuthenticated = computed(() => this.session() !== null);
  readonly username = computed(() => this.session()?.username ?? null);
  readonly isAdmin = computed(() => this.session()?.roles.includes('ADMIN') ?? false);

  login(username: string, password: string, roles: readonly Role[] = ['USER']): void {
    this.session.set({
      username,
      roles,
      authorization: `Basic ${btoa(`${username}:${password}`)}`,
    });
  }

  logout(): void {
    this.session.set(null);
  }

  authorizationHeader(): string | null {
    return this.session()?.authorization ?? null;
  }
}
