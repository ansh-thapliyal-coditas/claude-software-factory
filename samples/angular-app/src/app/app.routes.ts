import { Routes } from '@angular/router';

import { NotFound } from './not-found/not-found';

export const routes: Routes = [
  { path: '', pathMatch: 'full', redirectTo: 'books' },
  { path: 'books', loadChildren: () => import('./books/books.routes').then((m) => m.BOOK_ROUTES) },
  { path: '**', component: NotFound, title: 'Page not found' },
];
