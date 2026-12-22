import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { Book, CreateBookRequest, Page } from './book.model';
import { BookService } from './book.service';

const BOOK: Book = {
  id: 1,
  title: 'Domain-Driven Design',
  isbn: '9780321125217',
  publishedYear: 2003,
  description: 'Tackling complexity in the heart of software.',
  authorId: 7,
  authorName: 'Eric Evans',
};

describe('BookService', () => {
  let service: BookService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    service = TestBed.inject(BookService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('searches books with query and paging parameters', () => {
    const page: Page<Book> = { content: [BOOK], totalElements: 1, number: 2, size: 5 };
    let result: Page<Book> | undefined;

    service.search('design', 2, 5).subscribe((p) => (result = p));

    const req = http.expectOne((r) => r.url === '/api/books');
    expect(req.request.method).toBe('GET');
    expect(req.request.params.get('q')).toBe('design');
    expect(req.request.params.get('page')).toBe('2');
    expect(req.request.params.get('size')).toBe('5');
    req.flush(page);

    expect(result).toEqual(page);
  });

  it('uses defaults when searching without arguments', () => {
    service.search().subscribe();

    const req = http.expectOne((r) => r.url === '/api/books');
    expect(req.request.params.get('q')).toBe('');
    expect(req.request.params.get('page')).toBe('0');
    expect(req.request.params.get('size')).toBe('10');
    req.flush({ content: [], totalElements: 0, number: 0, size: 10 });
  });

  it('fetches a single book by id', () => {
    let result: Book | undefined;

    service.getById(1).subscribe((b) => (result = b));

    const req = http.expectOne('/api/books/1');
    expect(req.request.method).toBe('GET');
    req.flush(BOOK);
    expect(result).toEqual(BOOK);
  });

  it('creates a book with POST', () => {
    const request: CreateBookRequest = {
      title: BOOK.title,
      isbn: BOOK.isbn,
      publishedYear: BOOK.publishedYear,
      description: BOOK.description,
      authorId: BOOK.authorId,
    };
    let result: Book | undefined;

    service.create(request).subscribe((b) => (result = b));

    const req = http.expectOne('/api/books');
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual(request);
    req.flush(BOOK, { status: 201, statusText: 'Created' });
    expect(result).toEqual(BOOK);
  });
});
