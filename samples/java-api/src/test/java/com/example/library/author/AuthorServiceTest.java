package com.example.library.author;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

import com.example.library.book.Book;
import com.example.library.book.BookRepository;
import com.example.library.book.BookResponse;
import com.example.library.common.ResourceNotFoundException;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Sort;
import org.springframework.test.util.ReflectionTestUtils;

@ExtendWith(MockitoExtension.class)
class AuthorServiceTest {

    @Mock
    private AuthorRepository authorRepository;

    @Mock
    private BookRepository bookRepository;

    @InjectMocks
    private AuthorService authorService;

    private static Author author(long id, String name) {
        var author = new Author(name);
        ReflectionTestUtils.setField(author, "id", id);
        return author;
    }

    @Test
    void findAllReturnsAuthorsSortedByName() {
        when(authorRepository.findAll(Sort.by("name")))
                .thenReturn(List.of(author(1L, "Ann"), author(2L, "Bob")));

        assertThat(authorService.findAll()).extracting(AuthorResponse::name).containsExactly("Ann", "Bob");
    }

    @Test
    void createSavesTrimmedName() {
        when(authorRepository.save(any(Author.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var response = authorService.create(new AuthorRequest("  Ann  "));

        assertThat(response.name()).isEqualTo("Ann");
    }

    @Test
    void findBooksReturnsBooksOfAuthor() {
        var author = author(1L, "Ann");
        when(authorRepository.existsById(1L)).thenReturn(true);
        when(bookRepository.findByAuthorIdOrderByTitle(1L))
                .thenReturn(List.of(new Book("Title", "9780000000011", 2000, null, author)));

        assertThat(authorService.findBooks(1L)).extracting(BookResponse::authorName).containsExactly("Ann");
    }

    @Test
    void findBooksThrowsForUnknownAuthor() {
        when(authorRepository.existsById(9L)).thenReturn(false);

        assertThatThrownBy(() -> authorService.findBooks(9L)).isInstanceOf(ResourceNotFoundException.class);
    }
}
