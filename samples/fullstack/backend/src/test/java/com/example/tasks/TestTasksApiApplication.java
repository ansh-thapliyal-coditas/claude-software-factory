package com.example.tasks;

import org.springframework.boot.SpringApplication;

public class TestTasksApiApplication {

	public static void main(String[] args) {
		SpringApplication.from(TasksApiApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
