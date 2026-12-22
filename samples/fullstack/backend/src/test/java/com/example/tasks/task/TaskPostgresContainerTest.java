package com.example.tasks.task;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.test.context.ActiveProfiles;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

import static org.assertj.core.api.Assertions.assertThat;

/** Runs against a real PostgreSQL; skipped automatically when Docker is not available. */
@SpringBootTest
@ActiveProfiles("test")
@Testcontainers(disabledWithoutDocker = true)
class TaskPostgresContainerTest {

	@Container
	@ServiceConnection
	static PostgreSQLContainer postgres = new PostgreSQLContainer("postgres:17-alpine");

	@Autowired
	private TaskService service;

	@Test
	void createsAndReadsTaskInPostgres() {
		TaskResponse created = service.create(new TaskRequest("Postgres", null, TaskStatus.IN_PROGRESS, null));

		assertThat(service.get(created.id()).status()).isEqualTo(TaskStatus.IN_PROGRESS);
		assertThat(service.list(TaskStatus.IN_PROGRESS)).extracting(TaskResponse::id).contains(created.id());
	}

}
