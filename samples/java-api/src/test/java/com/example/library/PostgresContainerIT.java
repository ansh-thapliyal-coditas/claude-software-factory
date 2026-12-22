package com.example.library;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.library.author.AuthorRequest;
import com.example.library.author.AuthorService;
import com.example.library.book.BookRequest;
import com.example.library.book.BookService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.data.domain.PageRequest;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

/**
 * Runs the Liquibase migrations and persistence layer against a real PostgreSQL.
 * Skipped automatically when Docker is not available.
 */
@SpringBootTest
@Testcontainers(disabledWithoutDocker = true)
class PostgresContainerIT {

    @Container
    @ServiceConnection
    static PostgreSQLContainer postgres = new PostgreSQLContainer("postgres:17-alpine");

    @Autowired
    private AuthorService authorService;

    @Autowired
    private BookService bookService;

    @Test
    void persistsAndReadsBooks() {
        var author = authorService.create(new AuthorRequest("Container Author"));
        var book = bookService.create(
                new BookRequest("Container Book", "9782222222222", 2010, null, author.id()));

        assertThat(bookService.findById(book.id()).authorName()).isEqualTo("Container Author");
        assertThat(bookService.search(null, PageRequest.of(0, 10)).getTotalElements()).isEqualTo(1);
    }
}
