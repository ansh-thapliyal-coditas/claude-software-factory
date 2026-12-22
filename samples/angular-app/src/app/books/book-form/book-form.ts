import { Component, inject, signal } from '@angular/core';
import { NonNullableFormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterLink } from '@angular/router';

import { CreateBookRequest } from '../book.model';
import { BookService } from '../book.service';

/** ISBN-10 or ISBN-13, optionally separated by hyphens or spaces. */
export const ISBN_PATTERN = /^(?:97[89][- ]?)?(?:\d[- ]?){9}[\dX]$/;

@Component({
  selector: 'app-book-form',
  imports: [ReactiveFormsModule, RouterLink],
  templateUrl: './book-form.html',
  styleUrl: './book-form.css',
})
export class BookForm {
  private readonly fb = inject(NonNullableFormBuilder);
  private readonly bookService = inject(BookService);
  private readonly router = inject(Router);

  protected readonly currentYear = new Date().getFullYear();
  protected readonly submitting = signal(false);

  readonly form = this.fb.group({
    title: ['', [Validators.required, Validators.maxLength(200)]],
    isbn: ['', [Validators.required, Validators.pattern(ISBN_PATTERN)]],
    publishedYear: [
      this.currentYear,
      [Validators.required, Validators.min(0), Validators.max(this.currentYear)],
    ],
    description: ['', [Validators.maxLength(2000)]],
    authorId: [null as number | null, [Validators.required, Validators.min(1)]],
  });

  protected showErrors(name: keyof typeof this.form.controls): boolean {
    const control = this.form.controls[name];
    return control.invalid && (control.touched || control.dirty);
  }

  submit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }
    const value = this.form.getRawValue();
    const request: CreateBookRequest = {
      title: value.title.trim(),
      isbn: value.isbn.trim(),
      publishedYear: Number(value.publishedYear),
      description: value.description.trim() || null,
      authorId: Number(value.authorId),
    };

    this.submitting.set(true);
    this.bookService.create(request).subscribe({
      next: (book) => {
        this.submitting.set(false);
        void this.router.navigate(['/books', book.id]);
      },
      error: () => this.submitting.set(false),
    });
  }
}
