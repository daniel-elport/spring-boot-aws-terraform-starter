package com.codesmart.starter.note;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.net.URI;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Limit;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/** The example feature. Delete this package and the first changeset, then add your own. */
@RestController
@RequestMapping("/api/notes")
class NoteController {

    record NoteRequest(@NotBlank @Size(max = 120) String title, @NotBlank @Size(max = 10_000) String body) {
    }

    record NoteResponse(UUID id, String title, String body, Instant createdAt) {

        static NoteResponse of(Note note) {
            return new NoteResponse(note.getId(), note.getTitle(), note.getBody(), note.getCreatedAt());
        }
    }

    private final NoteRepository notes;

    NoteController(NoteRepository notes) {
        this.notes = notes;
    }

    @GetMapping
    List<NoteResponse> latest(@RequestParam(defaultValue = "20") @Min(1) @Max(100) int limit) {
        return notes.findAllByOrderByCreatedAtDesc(Limit.of(limit)).stream().map(NoteResponse::of).toList();
    }

    @GetMapping("/{id}")
    NoteResponse byId(@PathVariable UUID id) {
        return notes.findById(id).map(NoteResponse::of)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "No note with id " + id));
    }

    @PostMapping
    ResponseEntity<NoteResponse> create(@Valid @RequestBody NoteRequest request) {
        Note note = notes.save(new Note(request.title(), request.body()));
        return ResponseEntity.created(URI.create("/api/notes/" + note.getId())).body(NoteResponse.of(note));
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(@PathVariable UUID id) {
        notes.deleteById(id);
    }
}
