package com.example.tasks.config;

import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;

import com.example.tasks.task.TaskResponse;
import com.example.tasks.task.TaskStatus;
import org.junit.jupiter.api.Test;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.serializer.RedisSerializer;

import static org.assertj.core.api.Assertions.assertThat;

class CacheConfigTest {

	@Test
	void usesConfiguredTtl() {
		RedisCacheConfiguration config = new CacheConfig().redisCacheConfiguration(Duration.ofMinutes(5));

		assertThat(config.getTtlFunction().getTimeToLive("key", "value")).isEqualTo(Duration.ofMinutes(5));
	}

	@Test
	void jsonSerializerRoundTripsTaskResponse() {
		RedisSerializer<Object> serializer = CacheConfig.jsonRedisSerializer();
		TaskResponse task = new TaskResponse(1L, "Cache me", "json", TaskStatus.DONE, LocalDate.of(2026, 3, 1),
				Instant.parse("2026-01-01T10:15:30Z"));

		byte[] json = serializer.serialize(task);

		assertThat(new String(json)).contains("\"title\":\"Cache me\"");
		assertThat(serializer.deserialize(json)).isEqualTo(task);
	}

}
