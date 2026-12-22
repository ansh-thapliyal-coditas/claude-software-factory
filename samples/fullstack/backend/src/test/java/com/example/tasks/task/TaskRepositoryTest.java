package com.example.tasks.task;

import java.time.LocalDate;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.test.context.ActiveProfiles;

import static org.assertj.core.api.Assertions.assertThat;

/** Runs against H2 in PostgreSQL mode with the real Liquibase schema ({@code ddl-auto=validate}). */
@DataJpaTest
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
@ActiveProfiles("test")
class TaskRepositoryTest {

	@Autowired
	private TaskRepository repository;

	@Test
	void savesTaskAndSetsCreatedAt() {
		Task saved = repository.saveAndFlush(new Task("Persist me", "desc", TaskStatus.TODO, LocalDate.now()));

		assertThat(saved.getId()).isNotNull();
		assertThat(saved.getCreatedAt()).isNotNull();
	}

	@Test
	void findsTasksByStatus() {
		repository.save(new Task("todo", null, TaskStatus.TODO, null));
		repository.save(new Task("done", null, TaskStatus.DONE, null));
		repository.flush();

		assertThat(repository.findAllByStatusOrderByCreatedAtDesc(TaskStatus.DONE)).extracting(Task::getTitle)
			.containsExactly("done");
	}

}
