package com.example.library.book;

import com.example.library.author.Author;
import com.example.library.author.AuthorRepository;
import com.example.library.common.DuplicateIsbnException;
import com.example.library.common.ResourceNotFoundException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

@Service
public class BookService {

    private final BookRepository bookRepository;
    private final AuthorRepository authorRepository;

    public BookService(BookRepository bookRepository, AuthorRepository authorRepository) {
        this.bookRepository = bookRepository;
        this.authorRepository = authorRepository;
    }

    /**
     * Lists books, optionally filtered by a title search term.
     */
    @Transactional(readOnly = true)
    public Page<BookResponse> search(String query, Pageable pageable) {
        var page = StringUtils.hasText(query)
                ? bookRepository.findByTitleStartingWithIgnoreCase(query.strip(), pageable)
                : bookRepository.findAll(pageable);
        return page.map(BookResponse::from);
    }

    @Transactional(readOnly = true)
    public BookResponse findById(Long id) {
        return BookResponse.from(getBook(id));
    }

    @Transactional
    public BookResponse create(BookRequest request) {
        if (bookRepository.existsByIsbn(request.isbn())) {
            throw new DuplicateIsbnException(request.isbn());
        }
        var book = new Book(
                request.title().strip(),
                request.isbn(),
                request.publishedYear(),
                request.description(),
                getAuthor(request.authorId()));
        return BookResponse.from(bookRepository.save(book));
    }

    @Transactional
    public BookResponse update(Long id, BookRequest request) {
        var book = getBook(id);
        if (bookRepository.existsByIsbnAndIdNot(request.isbn(), id)) {
            throw new DuplicateIsbnException(request.isbn());
        }
        book.setTitle(request.title().strip());
        book.setIsbn(request.isbn());
        book.setPublishedYear(request.publishedYear());
        book.setDescription(request.description());
        book.setAuthor(getAuthor(request.authorId()));
        return BookResponse.from(book);
    }

    @Transactional
    public void delete(Long id) {
        bookRepository.delete(getBook(id));
    }

    private Book getBook(Long id) {
        return bookRepository.findById(id)
                .orElseThrow(() -> ResourceNotFoundException.of("Book", id));
    }

    private Author getAuthor(Long authorId) {
        return authorRepository.findById(authorId)
                .orElseThrow(() -> ResourceNotFoundException.of("Author", authorId));
    }
}
