package com.example.tasks.task;

import java.time.Instant;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.willThrow;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(TaskController.class)
class TaskControllerTest {

	private static final TaskResponse TASK = new TaskResponse(1L, "Write tests", null, TaskStatus.TODO, null,
			Instant.parse("2026-01-01T00:00:00Z"));

	@Autowired
	private MockMvc mvc;

	@MockitoBean
	private TaskService service;

	@Test
	void listFiltersByStatus() throws Exception {
		given(service.list(TaskStatus.TODO)).willReturn(List.of(TASK));

		mvc.perform(get("/api/tasks").param("status", "TODO"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$[0].title").value("Write tests"));
	}

	@Test
	void listRejectsUnknownStatus() throws Exception {
		mvc.perform(get("/api/tasks").param("status", "NOPE"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.status").value(400));
	}

	@Test
	void getReturnsProblemDetailWhenMissing() throws Exception {
		given(service.get(99L)).willThrow(new TaskNotFoundException(99L));

		mvc.perform(get("/api/tasks/99"))
			.andExpect(status().isNotFound())
			.andExpect(header().string("Content-Type", MediaType.APPLICATION_PROBLEM_JSON_VALUE))
			.andExpect(jsonPath("$.title").value("Task not found"))
			.andExpect(jsonPath("$.status").value(404));
	}

	@Test
	void createReturns201WithLocation() throws Exception {
		given(service.create(any(TaskRequest.class))).willReturn(TASK);

		mvc.perform(post("/api/tasks").contentType(MediaType.APPLICATION_JSON)
			.content("{\"title\":\"Write tests\",\"status\":\"TODO\"}"))
			.andExpect(status().isCreated())
			.andExpect(header().string("Location", "/api/tasks/1"))
			.andExpect(jsonPath("$.id").value(1));
	}

	@Test
	void createRejectsInvalidBody() throws Exception {
		mvc.perform(post("/api/tasks").contentType(MediaType.APPLICATION_JSON).content("{\"title\":\"\"}"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.title").value("Validation failed"))
			.andExpect(jsonPath("$.errors.title").exists())
			.andExpect(jsonPath("$.errors.status").exists());
	}

	@Test
	void deleteReturns404WhenMissing() throws Exception {
		willThrow(new TaskNotFoundException(5L)).given(service).delete(5L);

		mvc.perform(delete("/api/tasks/5")).andExpect(status().isNotFound());
	}

	@Test
	void corsAllowsOnlyAngularDevServer() throws Exception {
		mvc.perform(options("/api/tasks").header("Origin", "http://localhost:4200")
			.header("Access-Control-Request-Method", "GET"))
			.andExpect(status().isOk())
			.andExpect(header().string("Access-Control-Allow-Origin", "http://localhost:4200"));

		mvc.perform(options("/api/tasks").header("Origin", "http://evil.example")
			.header("Access-Control-Request-Method", "GET"))
			.andExpect(status().isForbidden());
	}

}
