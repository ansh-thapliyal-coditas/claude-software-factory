package com.example.library;

import static org.hamcrest.Matchers.hasSize;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

/**
 * Full application on an in-memory H2 database (PostgreSQL mode) with Liquibase migrations.
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class BookApiIT {

    private static final String USER_PASSWORD = UUID.randomUUID().toString();
    private static final String ADMIN_PASSWORD = UUID.randomUUID().toString();

    @DynamicPropertySource
    static void credentials(DynamicPropertyRegistry registry) {
        registry.add("app.security.user-password", () -> USER_PASSWORD);
        registry.add("app.security.admin-password", () -> ADMIN_PASSWORD);
    }

    @Autowired
    private MockMvc mockMvc;

    private static RequestPostProcessor admin() {
        return httpBasic("admin", ADMIN_PASSWORD);
    }

    private static RequestPostProcessor user() {
        return httpBasic("user", USER_PASSWORD);
    }

    @Test
    void bookLifecycle() throws Exception {
        var authorJson = mockMvc.perform(post("/api/authors").with(admin())
                        .contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"Ursula Sample\"}"))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        long authorId = ((Number) JsonPath.read(authorJson, "$.id")).longValue();

        var bookBody = """
                {"title":"Wizard Of Examples","isbn":"9781111111111","publishedYear":1968,
                 "description":"Dummy","authorId":%d}
                """.formatted(authorId);
        var bookJson = mockMvc.perform(post("/api/books").with(admin())
                        .contentType(MediaType.APPLICATION_JSON).content(bookBody))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        long bookId = ((Number) JsonPath.read(bookJson, "$.id")).longValue();

        mockMvc.perform(get("/api/books/{id}", bookId).with(user()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.authorName").value("Ursula Sample"));

        mockMvc.perform(get("/api/books").param("q", "wizard").with(user()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content", hasSize(1)));

        mockMvc.perform(get("/api/authors/{id}/books", authorId).with(user()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].isbn").value("9781111111111"));

        mockMvc.perform(post("/api/books").with(admin())
                        .contentType(MediaType.APPLICATION_JSON).content(bookBody))
                .andExpect(status().isConflict());

        mockMvc.perform(put("/api/books/{id}", bookId).with(admin())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(bookBody.replace("Wizard Of Examples", "Wizard Revised")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.title").value("Wizard Revised"));

        mockMvc.perform(delete("/api/books/{id}", bookId).with(user()))
                .andExpect(status().isForbidden());

        mockMvc.perform(delete("/api/books/{id}", bookId).with(admin()))
                .andExpect(status().isNoContent());

        mockMvc.perform(get("/api/books/{id}", bookId).with(user()))
                .andExpect(status().isNotFound());
    }

    @Test
    void authorsRequireAuthentication() throws Exception {
        mockMvc.perform(get("/api/authors"))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/authors").with(httpBasic("user", "wrong-" + USER_PASSWORD)))
                .andExpect(status().isUnauthorized());
        mockMvc.perform(get("/api/authors").with(user()))
                .andExpect(status().isOk());
    }

    @Test
    void unknownAuthorBooksReturns404() throws Exception {
        mockMvc.perform(get("/api/authors/{id}/books", 987654).with(user()))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.title").value("Resource not found"));
    }

    @Test
    void healthIsPublic() throws Exception {
        mockMvc.perform(get("/actuator/health"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("UP"));
    }
}
