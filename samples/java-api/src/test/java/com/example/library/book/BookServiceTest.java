package com.example.library.book;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.example.library.author.Author;
import com.example.library.author.AuthorRepository;
import com.example.library.common.DuplicateIsbnException;
import com.example.library.common.ResourceNotFoundException;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.test.util.ReflectionTestUtils;

@ExtendWith(MockitoExtension.class)
class BookServiceTest {

    @Mock
    private BookRepository bookRepository;

    @Mock
    private AuthorRepository authorRepository;

    @InjectMocks
    private BookService bookService;

    private Author author;
    private Book book;

    @BeforeEach
    void setUp() {
        author = new Author("Jane Sample");
        ReflectionTestUtils.setField(author, "id", 1L);
        book = new Book("Sample Title", "9780000000011", 2001, "A description", author);
        ReflectionTestUtils.setField(book, "id", 10L);
    }

    private static BookRequest request(String isbn) {
        return new BookRequest("  New Title ", isbn, 2020, "desc", 1L);
    }

    @Test
    void searchWithoutQueryListsAllBooks() {
        var pageable = PageRequest.of(0, 20);
        when(bookRepository.findAll(pageable)).thenReturn(new PageImpl<>(List.of(book), pageable, 1));

        var result = bookService.search(null, pageable);

        assertThat(result.getContent()).extracting(BookResponse::title).containsExactly("Sample Title");
        verify(bookRepository, never()).findByTitleStartingWithIgnoreCase(any(), any());
    }

    @Test
    void searchWithQueryUsesTitleSearch() {
        var pageable = PageRequest.of(0, 20);
        when(bookRepository.findByTitleStartingWithIgnoreCase("sample", pageable))
                .thenReturn(new PageImpl<>(List.of(book), pageable, 1));

        var result = bookService.search(" sample ", pageable);

        assertThat(result.getTotalElements()).isEqualTo(1);
        assertThat(result.getContent().getFirst().authorName()).isEqualTo("Jane Sample");
    }

    @Test
    void findByIdReturnsBook() {
        when(bookRepository.findById(10L)).thenReturn(Optional.of(book));

        var response = bookService.findById(10L);

        assertThat(response.id()).isEqualTo(10L);
        assertThat(response.authorId()).isEqualTo(1L);
    }

    @Test
    void findByIdThrowsWhenMissing() {
        when(bookRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> bookService.findById(99L))
                .isInstanceOf(ResourceNotFoundException.class)
                .hasMessageContaining("Book 99");
    }

    @Test
    void createSavesBook() {
        when(bookRepository.existsByIsbn("9780000000028")).thenReturn(false);
        when(authorRepository.findById(1L)).thenReturn(Optional.of(author));
        when(bookRepository.save(any(Book.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var response = bookService.create(request("9780000000028"));

        assertThat(response.title()).isEqualTo("New Title");
        assertThat(response.isbn()).isEqualTo("9780000000028");
    }

    @Test
    void createRejectsDuplicateIsbn() {
        when(bookRepository.existsByIsbn("9780000000011")).thenReturn(true);

        assertThatThrownBy(() -> bookService.create(request("9780000000011")))
                .isInstanceOf(DuplicateIsbnException.class);
        verify(bookRepository, never()).save(any());
    }

    @Test
    void createRejectsUnknownAuthor() {
        when(bookRepository.existsByIsbn("9780000000028")).thenReturn(false);
        when(authorRepository.findById(1L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> bookService.create(request("9780000000028")))
                .isInstanceOf(ResourceNotFoundException.class)
                .hasMessageContaining("Author 1");
    }

    @Test
    void updateChangesFields() {
        when(bookRepository.findById(10L)).thenReturn(Optional.of(book));
        when(bookRepository.existsByIsbnAndIdNot("9780000000028", 10L)).thenReturn(false);
        when(authorRepository.findById(1L)).thenReturn(Optional.of(author));

        var response = bookService.update(10L, request("9780000000028"));

        assertThat(response.title()).isEqualTo("New Title");
        assertThat(book.getIsbn()).isEqualTo("9780000000028");
        assertThat(book.getPublishedYear()).isEqualTo(2020);
    }

    @Test
    void updateRejectsIsbnOfAnotherBook() {
        when(bookRepository.findById(10L)).thenReturn(Optional.of(book));
        when(bookRepository.existsByIsbnAndIdNot("9780000000028", 10L)).thenReturn(true);

        assertThatThrownBy(() -> bookService.update(10L, request("9780000000028")))
                .isInstanceOf(DuplicateIsbnException.class);
    }

    @Test
    void deleteRemovesBook() {
        when(bookRepository.findById(10L)).thenReturn(Optional.of(book));

        bookService.delete(10L);

        verify(bookRepository).delete(book);
    }

    @Test
    void deleteThrowsWhenMissing() {
        when(bookRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> bookService.delete(99L)).isInstanceOf(ResourceNotFoundException.class);
    }
}
