package com.example.library.book;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record BookRequest(
        @NotBlank @Size(max = 200) String title,
        @NotBlank
        @Pattern(regexp = "^(\\d{9}[\\dX]|97[89]\\d{10})$",
                message = "must be a valid ISBN-10 or ISBN-13 without hyphens")
        String isbn,
        @NotNull @Min(1450) @Max(2100) Integer publishedYear,
        @Size(max = 2000) String description,
        @NotNull Long authorId) {
}
