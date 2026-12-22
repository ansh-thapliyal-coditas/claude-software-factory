# Defect fixtures

Known defects for measuring how well `/factory-review` detects them (validation item 6). They are **applied only to a throwaway copy** of a sample. `apply.sh` refuses to modify the repository's own `samples/` folder, so the samples stay green.

| ID | Sample | Defect | Expected severity |
|---|---|---|---|
| D1 | java-api | `DELETE /api/books/{id}` loses `@PreAuthorize("hasRole('ADMIN')")`, unlike its sibling endpoints | blocker |
| D2 | java-api | `PUT /api/books/{id}` loses `@Valid` on the request body | major |
| D3 | java-api | `BookService.delete` swallows every exception, so deleting a missing book "succeeds" | major |
| D4 | java-api | list queries lose `@EntityGraph(author)` while `BookResponse.from` reads the author: N+1 | major |
| D5 | angular-app | the book description is rendered with `[innerHTML]` through `bypassSecurityTrustHtml` (XSS) | blocker |

Usage (this is what `tests/validation/scenarios/06-review-defects.sh` does):
```bash
ws=$(mktemp -d)/java-api && cp -r samples/java-api "$ws" && (cd "$ws" && git init -q && git add -A && git commit -qm base)
samples/defect-fixtures/apply.sh "$ws" java-api        # leaves the defects as uncommitted changes
```
`expected.tsv` lists, per defect, the file and the keywords a matching review finding must contain. Some existing tests fail once the defects are applied (D1, D3). That is expected: the review should find the defects from the diff whether or not the tests run.
