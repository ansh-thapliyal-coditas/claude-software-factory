import { Injectable, signal } from '@angular/core';

/** Holds the most recent HTTP error message so any page can display it. */
@Injectable({ providedIn: 'root' })
export class ErrorState {
  readonly message = signal<string | null>(null);

  set(message: string): void {
    this.message.set(message);
  }

  clear(): void {
    this.message.set(null);
  }
}
