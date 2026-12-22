import { Component, inject } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { catchError, map, of, switchMap } from 'rxjs';

import { Book } from '../book.model';
import { BookService } from '../book.service';

@Component({
  selector: 'app-book-detail',
  imports: [RouterLink],
  templateUrl: './book-detail.html',
})
export class BookDetail {
  private readonly route = inject(ActivatedRoute);
  private readonly bookService = inject(BookService);

  /** `undefined` while loading, `null` when the book could not be loaded. */
  protected readonly book = toSignal<Book | null | undefined>(
    this.route.paramMap.pipe(
      map((params) => Number(params.get('id'))),
      switchMap((id) =>
        Number.isInteger(id) && id > 0
          ? this.bookService.getById(id).pipe(catchError(() => of(null)))
          : of(null),
      ),
    ),
    { initialValue: undefined },
  );
}
