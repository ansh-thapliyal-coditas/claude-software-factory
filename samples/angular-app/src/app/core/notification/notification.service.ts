import { Injectable, signal } from '@angular/core';

export type NotificationKind = 'error' | 'info';

export interface Notification {
  kind: NotificationKind;
  message: string;
}

/** Holds the single, most recent user-facing notification. */
@Injectable({ providedIn: 'root' })
export class NotificationService {
  private readonly current = signal<Notification | null>(null);

  readonly notification = this.current.asReadonly();

  error(message: string): void {
    this.current.set({ kind: 'error', message });
  }

  info(message: string): void {
    this.current.set({ kind: 'info', message });
  }

  clear(): void {
    this.current.set(null);
  }
}
