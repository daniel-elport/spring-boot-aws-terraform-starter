package com.codesmart.starter.note;

import static org.assertj.core.api.Assertions.assertThat;

import com.codesmart.starter.PostgresTest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.assertj.MockMvcTester;
import org.springframework.test.web.servlet.assertj.MvcTestResult;

@PostgresTest
class NoteApiTest {

    @Autowired
    MockMvcTester mvc;

    @Autowired
    NoteRepository notes;

    @BeforeEach
    void emptyTable() {
        notes.deleteAll();
    }

    @Test
    void createdNoteCanBeReadBackFromItsLocation() {
        MvcTestResult created = create("Pool size", "Default is 10");

        assertThat(created).hasStatus(HttpStatus.CREATED);
        String location = created.getResponse().getHeader("Location");
        assertThat(mvc.get().uri(location)).hasStatusOk()
                .bodyJson().extractingPath("$.title").isEqualTo("Pool size");
    }

    @Test
    void listsNewestFirstAndRespectsTheLimit() {
        create("first", "a");
        create("second", "b");
        create("third", "c");

        assertThat(mvc.get().uri("/api/notes?limit=2")).hasStatusOk()
                .bodyJson().extractingPath("$[*].title").asArray().containsExactly("third", "second");
    }

    @Test
    void blankTitleIsRejectedAsProblemDetail() {
        assertThat(create(" ", "body")).hasStatus(HttpStatus.BAD_REQUEST)
                .hasContentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON);
    }

    @Test
    void limitAboveMaximumIsRejected() {
        assertThat(mvc.get().uri("/api/notes?limit=101")).hasStatus(HttpStatus.BAD_REQUEST);
    }

    @Test
    void unknownNoteIsNotFound() {
        assertThat(mvc.get().uri("/api/notes/00000000-0000-0000-0000-000000000000"))
                .hasStatus(HttpStatus.NOT_FOUND)
                .hasContentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON);
    }

    @Test
    void deletedNoteIsGoneAndDeletingTwiceIsFine() {
        String location = create("temporary", "x").getResponse().getHeader("Location");

        assertThat(mvc.delete().uri(location)).hasStatus(HttpStatus.NO_CONTENT);
        assertThat(mvc.delete().uri(location)).hasStatus(HttpStatus.NO_CONTENT);
        assertThat(mvc.get().uri(location)).hasStatus(HttpStatus.NOT_FOUND);
    }

    private MvcTestResult create(String title, String body) {
        return mvc.post().uri("/api/notes").contentType(MediaType.APPLICATION_JSON)
                .content("""
                        {"title": "%s", "body": "%s"}
                        """.formatted(title, body))
                .exchange();
    }
}
