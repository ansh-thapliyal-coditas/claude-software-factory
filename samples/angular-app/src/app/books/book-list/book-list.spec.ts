import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { Book, Page } from '../book.model';
import { BookService } from '../book.service';
import { BookList } from './book-list';

function book(id: number, title: string): Book {
  return {
    id,
    title,
    isbn: '9780000000000',
    publishedYear: 2020,
    description: null,
    authorId: 1,
    authorName: 'Jane Doe',
  };
}

function pageOf(content: Book[], totalElements = content.length, number = 0): Page<Book> {
  return { content, totalElements, number, size: 10 };
}

describe('BookList', () => {
  let fixture: ComponentFixture<BookList>;
  let search: ReturnType<typeof vi.fn>;

  beforeEach(async () => {
    search = vi.fn().mockReturnValue(of(pageOf([book(1, 'Refactoring'), book(2, 'Clean Code')], 25)));

    await TestBed.configureTestingModule({
      imports: [BookList],
      providers: [provideRouter([]), { provide: BookService, useValue: { search } }],
    }).compileComponents();

    fixture = TestBed.createComponent(BookList);
    await fixture.whenStable();
  });

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;

  it('loads the first page on init and renders the books', () => {
    expect(search).toHaveBeenCalledWith('', 0, 10);
    const items = element().querySelectorAll('li.book');
    expect(items.length).toBe(2);
    expect(items[0].textContent).toContain('Refactoring');
    expect(items[1].querySelector('a')?.getAttribute('href')).toBe('/books/2');
    expect(element().textContent).toContain('Page 1 of 3');
  });

  it('searches with the entered query from the first page', async () => {
    search.mockReturnValue(of(pageOf([book(3, 'Clean Architecture')])));
    const input = element().querySelector<HTMLInputElement>('#book-search')!;
    input.value = '  clean ';
    input.dispatchEvent(new Event('input'));
    element().querySelector<HTMLButtonElement>('button[type="submit"]')!.click();
    await fixture.whenStable();

    expect(search).toHaveBeenLastCalledWith('clean', 0, 10);
    const items = element().querySelectorAll('li.book');
    expect(items.length).toBe(1);
    expect(items[0].textContent).toContain('Clean Architecture');
  });

  it('requests the next page when clicking Next', async () => {
    search.mockReturnValue(of(pageOf([book(11, 'Page two book')], 25, 1)));
    const next = Array.from(element().querySelectorAll('button')).find(
      (b) => b.textContent?.trim() === 'Next',
    )!;
    next.click();
    await fixture.whenStable();

    expect(search).toHaveBeenLastCalledWith('', 1, 10);
    expect(element().textContent).toContain('Page 2 of 3');
  });

  it('shows an empty state when there are no results', async () => {
    search.mockReturnValue(of(pageOf([])));
    element().querySelector<HTMLButtonElement>('button[type="submit"]')!.click();
    await fixture.whenStable();

    expect(element().querySelector('li.empty')?.textContent).toContain('No books found.');
  });
});
