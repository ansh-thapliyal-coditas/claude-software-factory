package com.example.tasks.task;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;

@ExtendWith(MockitoExtension.class)
class TaskServiceTest {

	@Mock
	private TaskRepository repository;

	@InjectMocks
	private TaskService service;

	@Test
	void listWithoutStatusReturnsAllTasks() {
		given(repository.findAllByOrderByCreatedAtDesc()).willReturn(List.of(new Task("a", null, TaskStatus.TODO, null)));

		assertThat(service.list(null)).extracting(TaskResponse::title).containsExactly("a");
	}

	@Test
	void listWithStatusFiltersByStatus() {
		given(repository.findAllByStatusOrderByCreatedAtDesc(TaskStatus.DONE)).willReturn(List.of());

		assertThat(service.list(TaskStatus.DONE)).isEmpty();
		verify(repository).findAllByStatusOrderByCreatedAtDesc(TaskStatus.DONE);
	}

	@Test
	void getThrowsWhenTaskIsMissing() {
		given(repository.findById(42L)).willReturn(Optional.empty());

		assertThatThrownBy(() -> service.get(42L)).isInstanceOf(TaskNotFoundException.class)
			.hasMessageContaining("42");
	}

	@Test
	void createSavesNewTask() {
		given(repository.save(any(Task.class))).willAnswer((invocation) -> invocation.getArgument(0));

		TaskResponse created = service
			.create(new TaskRequest("Write docs", "README", TaskStatus.TODO, LocalDate.of(2026, 1, 31)));

		assertThat(created.title()).isEqualTo("Write docs");
		assertThat(created.dueDate()).isEqualTo(LocalDate.of(2026, 1, 31));
	}

	@Test
	void updateChangesExistingTask() {
		Task existing = new Task("old", null, TaskStatus.TODO, null);
		given(repository.findById(1L)).willReturn(Optional.of(existing));
		given(repository.save(existing)).willReturn(existing);

		TaskResponse updated = service.update(1L, new TaskRequest("new", "desc", TaskStatus.DONE, null));

		assertThat(updated.title()).isEqualTo("new");
		assertThat(updated.status()).isEqualTo(TaskStatus.DONE);
	}

	@Test
	void deleteThrowsWhenTaskIsMissing() {
		given(repository.findById(7L)).willReturn(Optional.empty());

		assertThatThrownBy(() -> service.delete(7L)).isInstanceOf(TaskNotFoundException.class);
		verify(repository, never()).delete(any(Task.class));
	}

}
