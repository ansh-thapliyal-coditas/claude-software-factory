import { Routes } from '@angular/router';

import { adminGuard } from '../core/auth/admin.guard';
import { BookDetail } from './book-detail/book-detail';
import { BookForm } from './book-form/book-form';
import { BookList } from './book-list/book-list';

export const BOOK_ROUTES: Routes = [
  { path: '', component: BookList, title: 'Books' },
  { path: 'new', component: BookForm, canActivate: [adminGuard], title: 'New book' },
  { path: ':id', component: BookDetail, title: 'Book details' },
];
