import { ComponentFixture, TestBed } from '@angular/core/testing';
import { Router, provideRouter } from '@angular/router';
import { of } from 'rxjs';

import { Book } from '../book.model';
import { BookService } from '../book.service';
import { BookForm } from './book-form';

const CREATED: Book = {
  id: 42,
  title: 'Refactoring',
  isbn: '978-0134757599',
  publishedYear: 2018,
  description: null,
  authorId: 3,
  authorName: 'Martin Fowler',
};

describe('BookForm', () => {
  let fixture: ComponentFixture<BookForm>;
  let component: BookForm;
  let create: ReturnType<typeof vi.fn>;
  let navigate: ReturnType<typeof vi.spyOn>;

  beforeEach(async () => {
    create = vi.fn().mockReturnValue(of(CREATED));

    await TestBed.configureTestingModule({
      imports: [BookForm],
      providers: [provideRouter([]), { provide: BookService, useValue: { create } }],
    }).compileComponents();

    navigate = vi.spyOn(TestBed.inject(Router), 'navigate').mockResolvedValue(true);
    fixture = TestBed.createComponent(BookForm);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  const element = (): HTMLElement => fixture.nativeElement as HTMLElement;

  function fillValid(): void {
    component.form.setValue({
      title: 'Refactoring',
      isbn: '978-0134757599',
      publishedYear: 2018,
      description: '',
      authorId: 3,
    });
  }

  it('is invalid when empty and shows required errors on submit', async () => {
    component.form.controls.title.setValue('');
    element().querySelector<HTMLButtonElement>('button[type="submit"]')!.click();
    await fixture.whenStable();

    expect(component.form.invalid).toBe(true);
    expect(create).not.toHaveBeenCalled();
    expect(element().querySelector('[data-testid="title-error"]')?.textContent).toContain(
      'Title is required.',
    );
    expect(element().querySelector('[data-testid="isbn-error"]')).not.toBeNull();
    expect(element().querySelector('[data-testid="author-error"]')).not.toBeNull();
  });

  it('enforces the title max length of 200', () => {
    const title = component.form.controls.title;
    title.setValue('a'.repeat(200));
    expect(title.valid).toBe(true);
    title.setValue('a'.repeat(201));
    expect(title.hasError('maxlength')).toBe(true);
  });

  it('validates the ISBN format', () => {
    const isbn = component.form.controls.isbn;
    for (const valid of ['0306406152', '9780306406157', '978-0-306-40615-7', '080442957X']) {
      isbn.setValue(valid);
      expect(isbn.valid, valid).toBe(true);
    }
    for (const invalid of ['12345', 'not-an-isbn', '97803064061571']) {
      isbn.setValue(invalid);
      expect(isbn.hasError('pattern'), invalid).toBe(true);
    }
  });

  it('limits the published year to 0..current year', () => {
    const year = component.form.controls.publishedYear;
    const currentYear = new Date().getFullYear();
    year.setValue(-1);
    expect(year.hasError('min')).toBe(true);
    year.setValue(currentYear + 1);
    expect(year.hasError('max')).toBe(true);
    year.setValue(0);
    expect(year.valid).toBe(true);
    year.setValue(currentYear);
    expect(year.valid).toBe(true);
  });

  it('allows an empty description but limits it to 2000 characters', () => {
    const description = component.form.controls.description;
    description.setValue('');
    expect(description.valid).toBe(true);
    description.setValue('d'.repeat(2001));
    expect(description.hasError('maxlength')).toBe(true);
  });

  it('submits a trimmed request and navigates to the created book', async () => {
    fillValid();
    component.form.controls.title.setValue('  Refactoring  ');
    element().querySelector<HTMLButtonElement>('button[type="submit"]')!.click();
    await fixture.whenStable();

    expect(create).toHaveBeenCalledWith({
      title: 'Refactoring',
      isbn: '978-0134757599',
      publishedYear: 2018,
      description: null,
      authorId: 3,
    });
    expect(navigate).toHaveBeenCalledWith(['/books', 42]);
  });
});
