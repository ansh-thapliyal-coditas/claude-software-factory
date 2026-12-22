package com.example.library.book;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.example.library.author.Author;
import com.example.library.author.AuthorRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.test.context.ActiveProfiles;

@DataJpaTest
@ActiveProfiles("test")
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class BookRepositoryTest {

    @Autowired
    private BookRepository bookRepository;

    @Autowired
    private AuthorRepository authorRepository;

    private Author author;

    @BeforeEach
    void setUp() {
        author = authorRepository.save(new Author("Jane Sample"));
        bookRepository.save(new Book("The Hobbit", "9780000000011", 1937, null, author));
        bookRepository.save(new Book("Silmarillion", "9780000000028", 1977, null, author));
        bookRepository.flush();
    }

    @Test
    void titleSearchIgnoresCase() {
        var page = bookRepository.findByTitleStartingWithIgnoreCase("the", PageRequest.of(0, 10));

        assertThat(page.getContent()).extracting(Book::getTitle).containsExactly("The Hobbit");
    }

    @Test
    void findAllIsPagedAndSorted() {
        var page = bookRepository.findAll(PageRequest.of(0, 1, Sort.by("title")));

        assertThat(page.getTotalElements()).isEqualTo(2);
        assertThat(page.getContent()).extracting(Book::getTitle).containsExactly("Silmarillion");
    }

    @Test
    void findsBooksByAuthor() {
        assertThat(bookRepository.findByAuthorIdOrderByTitle(author.getId()))
                .extracting(Book::getTitle)
                .containsExactly("Silmarillion", "The Hobbit");
    }

    @Test
    void isbnExistenceChecks() {
        var hobbit = bookRepository.findByAuthorIdOrderByTitle(author.getId()).getLast();

        assertThat(bookRepository.existsByIsbn("9780000000011")).isTrue();
        assertThat(bookRepository.existsByIsbn("9780000000099")).isFalse();
        assertThat(bookRepository.existsByIsbnAndIdNot("9780000000011", hobbit.getId())).isFalse();
    }

    @Test
    void isbnIsUniqueInDatabase() {
        assertThatThrownBy(() -> bookRepository.saveAndFlush(
                new Book("Copy", "9780000000011", 2000, null, author)))
                .isInstanceOf(DataIntegrityViolationException.class);
    }
}
