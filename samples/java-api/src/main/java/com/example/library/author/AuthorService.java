package com.example.library.author;

import com.example.library.book.BookRepository;
import com.example.library.book.BookResponse;
import com.example.library.common.ResourceNotFoundException;
import java.util.List;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthorService {

    private final AuthorRepository authorRepository;
    private final BookRepository bookRepository;

    public AuthorService(AuthorRepository authorRepository, BookRepository bookRepository) {
        this.authorRepository = authorRepository;
        this.bookRepository = bookRepository;
    }

    @Transactional(readOnly = true)
    public List<AuthorResponse> findAll() {
        return authorRepository.findAll(Sort.by("name")).stream()
                .map(AuthorResponse::from)
                .toList();
    }

    @Transactional
    public AuthorResponse create(AuthorRequest request) {
        var saved = authorRepository.save(new Author(request.name().strip()));
        return AuthorResponse.from(saved);
    }

    @Transactional(readOnly = true)
    public List<BookResponse> findBooks(Long authorId) {
        if (!authorRepository.existsById(authorId)) {
            throw ResourceNotFoundException.of("Author", authorId);
        }
        return bookRepository.findByAuthorIdOrderByTitle(authorId).stream()
                .map(BookResponse::from)
                .toList();
    }
}
