# Spring Boot: good vs bad

## Controller returns an entity (bad) vs a DTO (good)
```java
// BAD: leaks JPA entity (lazy proxies, internal fields, Jackson recursion)
@GetMapping("/{id}") Book get(@PathVariable Long id) { return repo.findById(id).orElseThrow(); }

// GOOD
@GetMapping("/{id}") BookResponse get(@PathVariable long id) { return BookResponse.from(service.get(id)); }
```

## Swallowed exception (bad)
```java
try { publisher.send(event); } catch (Exception e) { log.warn("send failed"); }   // caller believes it succeeded
```
Good: let it propagate, or translate it to a domain exception and handle it explicitly. If failure is really acceptable, document why and record a metric.

## Check-then-insert race (bad) → constraint + mapping (good)
```java
if (repo.existsByIsbn(isbn)) throw new DuplicateIsbnException(isbn);   // fine as a fast path ...
repo.save(book);                                                       // ... but a concurrent insert still hits the unique index
```
```java
@ExceptionHandler(DataIntegrityViolationException.class)
ProblemDetail conflict(DataIntegrityViolationException e) {
  return ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT, "Resource already exists");
}
```

## Validation at the boundary
```java
public record BookRequest(
    @NotBlank @Size(max = 200) String title,
    @Pattern(regexp = "\\d{13}") String isbn,
    @Min(0) @Max(2100) int publishedYear) {}

@PostMapping ResponseEntity<BookResponse> create(@Valid @RequestBody BookRequest req, UriComponentsBuilder uri) { ... }
```

## Config with no secret defaults
```yaml
spring.datasource.password: ${DB_PASSWORD}        # GOOD: fails fast if missing
spring.datasource.password: ${DB_PASSWORD:admin}  # BAD: literal fallback secret
```

## Sealed result type
```java
sealed interface ReservationResult permits Reserved, Waitlisted, Rejected {}
record Reserved(long id) implements ReservationResult {}
record Waitlisted(int position) implements ReservationResult {}
record Rejected(String reason) implements ReservationResult {}

return switch (result) {
  case Reserved r   -> ResponseEntity.created(uri(r.id())).build();
  case Waitlisted w -> ResponseEntity.accepted().body(w);
  case Rejected x   -> ResponseEntity.unprocessableEntity().body(x);
};
```
