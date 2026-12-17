package com.codesmart.starter.note;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.UUID;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UuidGenerator;

@Entity
class Note {

    @Id
    @UuidGenerator
    private UUID id;

    private String title;

    private String body;

    @CreationTimestamp
    private Instant createdAt;

    protected Note() {
    }

    Note(String title, String body) {
        this.title = title;
        this.body = body;
    }

    UUID getId() {
        return id;
    }

    String getTitle() {
        return title;
    }

    String getBody() {
        return body;
    }

    Instant getCreatedAt() {
        return createdAt;
    }
}
