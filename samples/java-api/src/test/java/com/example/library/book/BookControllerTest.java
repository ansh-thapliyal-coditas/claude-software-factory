package com.example.library.book;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.example.library.common.DuplicateIsbnException;
import com.example.library.common.ResourceNotFoundException;
import com.example.library.config.SecurityConfig;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.http.MediaType;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(BookController.class)
@Import(SecurityConfig.class)
class BookControllerTest {

    private static final String VALID_BODY = """
            {"title":"Sample Title","isbn":"9780000000011","publishedYear":2001,
             "description":"A description","authorId":1}
            """;

    private static final BookResponse BOOK =
            new BookResponse(10L, "Sample Title", "9780000000011", 2001, "A description", 1L, "Jane Sample");

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private BookService bookService;

    @Test
    @WithMockUser(roles = "USER")
    void listReturnsPageOfBooks() throws Exception {
        when(bookService.search(isNull(), any(Pageable.class))).thenReturn(new PageImpl<>(List.of(BOOK)));

        mockMvc.perform(get("/api/books"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].title").value("Sample Title"))
                .andExpect(jsonPath("$.totalElements").value(1));
    }

    @Test
    @WithMockUser(roles = "USER")
    void getReturnsBook() throws Exception {
        when(bookService.findById(10L)).thenReturn(BOOK);

        mockMvc.perform(get("/api/books/10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isbn").value("9780000000011"))
                .andExpect(jsonPath("$.authorName").value("Jane Sample"));
    }

    @Test
    @WithMockUser(roles = "USER")
    void getReturns404WhenMissing() throws Exception {
        when(bookService.findById(99L)).thenThrow(ResourceNotFoundException.of("Book", 99L));

        mockMvc.perform(get("/api/books/99"))
                .andExpect(status().isNotFound())
                .andExpect(header().string("Content-Type", MediaType.APPLICATION_PROBLEM_JSON_VALUE))
                .andExpect(jsonPath("$.status").value(404))
                .andExpect(jsonPath("$.detail").value("Book 99 not found"));
    }

    @Test
    void getReturns401WithoutCredentials() throws Exception {
        mockMvc.perform(get("/api/books/10"))
                .andExpect(status().isUnauthorized());

        verifyNoInteractions(bookService);
    }

    @Test
    @WithMockUser(roles = "ADMIN")
    void createReturns201ForAdmin() throws Exception {
        when(bookService.create(any(BookRequest.class))).thenReturn(BOOK);

        mockMvc.perform(post("/api/books").contentType(MediaType.APPLICATION_JSON).content(VALID_BODY))
                .andExpect(status().isCreated())
                .andExpect(header().string("Location", "/api/books/10"))
                .andExpect(jsonPath("$.id").value(10));
    }

    @Test
    @WithMockUser(roles = "USER")
    void createReturns403ForUser() throws Exception {
        mockMvc.perform(post("/api/books").contentType(MediaType.APPLICATION_JSON).content(VALID_BODY))
                .andExpect(status().isForbidden());

        verifyNoInteractions(bookService);
    }

    @Test
    @WithMockUser(roles = "ADMIN")
    void createReturns400ForInvalidBody() throws Exception {
        var invalid = """
                {"title":"","isbn":"12-34","publishedYear":3000,"authorId":1}
                """;

        mockMvc.perform(post("/api/books").contentType(MediaType.APPLICATION_JSON).content(invalid))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.status").value(400))
                .andExpect(jsonPath("$.errors.title").exists())
                .andExpect(jsonPath("$.errors.isbn").exists())
                .andExpect(jsonPath("$.errors.publishedYear").exists());

        verifyNoInteractions(bookService);
    }

    @Test
    @WithMockUser(roles = "ADMIN")
    void createReturns409ForDuplicateIsbn() throws Exception {
        when(bookService.create(any(BookRequest.class))).thenThrow(new DuplicateIsbnException("9780000000011"));

        mockMvc.perform(post("/api/books").contentType(MediaType.APPLICATION_JSON).content(VALID_BODY))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.title").value("Duplicate ISBN"));
    }

    @Test
    @WithMockUser(roles = "ADMIN")
    void updateReturns200ForAdmin() throws Exception {
        when(bookService.update(eq(10L), any(BookRequest.class))).thenReturn(BOOK);

        mockMvc.perform(put("/api/books/10").contentType(MediaType.APPLICATION_JSON).content(VALID_BODY))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Sample Title"));
    }

    @Test
    @WithMockUser(roles = "ADMIN")
    void deleteReturns204ForAdmin() throws Exception {
        mockMvc.perform(delete("/api/books/10"))
                .andExpect(status().isNoContent());
    }

    @Test
    @WithMockUser(roles = "USER")
    void deleteReturns403ForUser() throws Exception {
        mockMvc.perform(delete("/api/books/10"))
                .andExpect(status().isForbidden());
    }
}
