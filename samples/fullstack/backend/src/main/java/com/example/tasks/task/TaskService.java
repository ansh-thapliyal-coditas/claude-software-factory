package com.example.tasks.task;

import java.util.List;

import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class TaskService {

	public static final String CACHE_NAME = "tasks";

	private final TaskRepository repository;

	public TaskService(TaskRepository repository) {
		this.repository = repository;
	}

	public List<TaskResponse> list(TaskStatus status) {
		List<Task> tasks = (status == null) ? repository.findAllByOrderByCreatedAtDesc()
				: repository.findAllByStatusOrderByCreatedAtDesc(status);
		return tasks.stream().map(TaskResponse::from).toList();
	}

	@Cacheable(CACHE_NAME)
	public TaskResponse get(Long id) {
		return TaskResponse.from(findTask(id));
	}

	@Transactional
	public TaskResponse create(TaskRequest request) {
		Task task = new Task(request.title(), request.description(), request.status(), request.dueDate());
		return TaskResponse.from(repository.save(task));
	}

	@Transactional
	@CacheEvict(cacheNames = CACHE_NAME, key = "#id")
	public TaskResponse update(Long id, TaskRequest request) {
		Task task = findTask(id);
		task.setTitle(request.title());
		task.setDescription(request.description());
		task.setStatus(request.status());
		task.setDueDate(request.dueDate());
		return TaskResponse.from(repository.save(task));
	}

	@Transactional
	@CacheEvict(cacheNames = CACHE_NAME, key = "#id")
	public void delete(Long id) {
		repository.delete(findTask(id));
	}

	private Task findTask(Long id) {
		return repository.findById(id).orElseThrow(() -> new TaskNotFoundException(id));
	}

}
