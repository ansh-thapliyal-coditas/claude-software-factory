package com.example.tasks.config;

import java.time.Duration;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.cache.RedisCacheConfiguration;
import org.springframework.data.redis.serializer.GenericJacksonJsonRedisSerializer;
import org.springframework.data.redis.serializer.RedisSerializationContext.SerializationPair;
import org.springframework.data.redis.serializer.RedisSerializer;
import tools.jackson.databind.jsontype.BasicPolymorphicTypeValidator;

/**
 * Enables caching. When {@code spring.cache.type=redis} Spring Boot picks up the
 * {@link RedisCacheConfiguration} bean below: values are stored as JSON with a
 * configurable TTL ({@code app.cache.ttl}).
 */
@Configuration(proxyBeanMethods = false)
@EnableCaching
public class CacheConfig {

	@Bean
	RedisCacheConfiguration redisCacheConfiguration(@Value("${app.cache.ttl:10m}") Duration ttl) {
		return RedisCacheConfiguration.defaultCacheConfig()
			.entryTtl(ttl)
			.disableCachingNullValues()
			.serializeValuesWith(SerializationPair.fromSerializer(jsonRedisSerializer()));
	}

	static RedisSerializer<Object> jsonRedisSerializer() {
		BasicPolymorphicTypeValidator typeValidator = BasicPolymorphicTypeValidator.builder()
			.allowIfSubType("com.example.tasks.")
			.allowIfSubType("java.")
			.build();
		return GenericJacksonJsonRedisSerializer.builder().enableDefaultTyping(typeValidator).build();
	}

}
