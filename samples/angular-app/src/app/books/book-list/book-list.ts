import { Component, OnInit, computed, inject, signal } from '@angular/core';
import { RouterLink } from '@angular/router';

import { AuthService } from '../../core/auth/auth.service';
import { Book } from '../book.model';
import { BookService, DEFAULT_PAGE_SIZE } from '../book.service';

@Component({
  selector: 'app-book-list',
  imports: [RouterLink],
  templateUrl: './book-list.html',
  styleUrl: './book-list.css',
})
export class BookList implements OnInit {
  private readonly bookService = inject(BookService);
  protected readonly auth = inject(AuthService);

  protected readonly query = signal('');
  protected readonly books = signal<Book[]>([]);
  protected readonly page = signal(0);
  protected readonly totalElements = signal(0);
  protected readonly loading = signal(false);

  protected readonly totalPages = computed(() =>
    Math.max(1, Math.ceil(this.totalElements() / DEFAULT_PAGE_SIZE)),
  );
  protected readonly hasPrevious = computed(() => this.page() > 0);
  protected readonly hasNext = computed(() => this.page() + 1 < this.totalPages());

  ngOnInit(): void {
    this.load(0);
  }

  protected onQueryInput(event: Event): void {
    this.query.set((event.target as HTMLInputElement).value);
  }

  protected search(event?: Event): void {
    event?.preventDefault();
    this.load(0);
  }

  protected previous(): void {
    if (this.hasPrevious()) {
      this.load(this.page() - 1);
    }
  }

  protected next(): void {
    if (this.hasNext()) {
      this.load(this.page() + 1);
    }
  }

  private load(page: number): void {
    this.loading.set(true);
    this.bookService.search(this.query().trim(), page, DEFAULT_PAGE_SIZE).subscribe({
      next: (result) => {
        this.books.set(result.content);
        this.totalElements.set(result.totalElements);
        this.page.set(result.number);
        this.loading.set(false);
      },
      error: () => this.loading.set(false),
    });
  }
}
