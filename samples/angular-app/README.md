# Library Catalogue (Angular sample)

A small Angular 21 single-page app for browsing and adding books in a library catalogue. It talks to a
REST API under `/api` (in development, `ng serve` proxies `/api` to `http://localhost:8080` via
`proxy.conf.json`).

Features: lazy-loaded `/books` list with search and pagination, book detail page, an admin-only
"new book" reactive form (functional `canActivate` guard), functional HTTP interceptors for the
in-memory `Authorization` header and for mapping RFC 7807 problem responses to user-friendly
notifications. The "Sign in as demo admin" button uses dummy credentials held in memory only.

## Commands

```bash
npm ci                     # install dependencies
npm start                  # dev server on http://localhost:4200 (proxies /api)
npm test -- --watch=false  # unit tests (Vitest + jsdom, no browser required)
npm run lint               # ESLint (angular-eslint)
npm run build              # production build into dist/
```
