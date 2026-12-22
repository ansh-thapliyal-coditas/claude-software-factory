package com.example.library.book;

public record BookResponse(
        Long id,
        String title,
        String isbn,
        Integer publishedYear,
        String description,
        Long authorId,
        String authorName) {

    public static BookResponse from(Book book) {
        var author = book.getAuthor();
        return new BookResponse(
                book.getId(),
                book.getTitle(),
                book.getIsbn(),
                book.getPublishedYear(),
                book.getDescription(),
                author.getId(),
                author.getName());
    }
}
