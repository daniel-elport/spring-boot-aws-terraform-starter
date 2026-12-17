--liquibase formatted sql

--changeset starter:001-create-note
CREATE TABLE note (
    id         uuid                     PRIMARY KEY,
    title      varchar(120)             NOT NULL,
    body       text                     NOT NULL,
    created_at timestamp with time zone NOT NULL
);

CREATE INDEX note_created_at_idx ON note (created_at DESC);
--rollback DROP TABLE note;
