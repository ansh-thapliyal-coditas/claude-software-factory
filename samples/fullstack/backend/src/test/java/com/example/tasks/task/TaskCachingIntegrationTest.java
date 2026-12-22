package com.example.tasks.task;

import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.cache.CacheManager;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;

/** Full context on H2 with the simple cache: verifies {@code @Cacheable}/{@code @CacheEvict} wiring. */
@SpringBootTest
@ActiveProfiles("test")
class TaskCachingIntegrationTest {

	@Autowired
	private TaskService service;

	@Autowired
	private CacheManager cacheManager;

	@MockitoBean
	private TaskRepository repository;

	@BeforeEach
	void clearCache() {
		cacheManager.getCacheNames().forEach((name) -> cacheManager.getCache(name).clear());
	}

	@Test
	void secondGetIsServedFromCache() {
		given(repository.findById(1L)).willReturn(Optional.of(new Task("cached", null, TaskStatus.TODO, null)));

		TaskResponse first = service.get(1L);
		TaskResponse second = service.get(1L);

		assertThat(second).isEqualTo(first);
		verify(repository, times(1)).findById(1L);
	}

	@Test
	void updateEvictsCachedTask() {
		Task task = new Task("before", null, TaskStatus.TODO, null);
		given(repository.findById(2L)).willReturn(Optional.of(task));
		given(repository.save(any(Task.class))).willAnswer((invocation) -> invocation.getArgument(0));

		service.get(2L);
		service.update(2L, new TaskRequest("after", null, TaskStatus.DONE, null));
		TaskResponse afterUpdate = service.get(2L);

		assertThat(afterUpdate.title()).isEqualTo("after");
		// get, update (lookup), get again after eviction
		verify(repository, times(3)).findById(2L);
	}

}
