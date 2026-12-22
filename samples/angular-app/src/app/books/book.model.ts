export interface Book {
  id: number;
  title: string;
  isbn: string;
  publishedYear: number;
  description: string | null;
  authorId: number;
  authorName: string;
}

export interface CreateBookRequest {
  title: string;
  isbn: string;
  publishedYear: number;
  description: string | null;
  authorId: number;
}

/** Spring Data style page envelope. */
export interface Page<T> {
  content: T[];
  totalElements: number;
  /** Zero-based page index. */
  number: number;
  size: number;
}
