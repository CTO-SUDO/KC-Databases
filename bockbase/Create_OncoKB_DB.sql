SELECT 'CREATE DATABASE oncokbdump'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'oncokbdump')
\gexec

\c oncokbdump

CREATE SCHEMA IF NOT EXISTS oncokb;

CREATE TABLE IF NOT EXISTS oncokb.biomarker_drug_associations
(
    gene         varchar not null,
    alteration   varchar not null,
    cancer_types varchar not null,
    timestamp    timestamp DEFAULT current_timestamp
);

CREATE TABLE IF NOT EXISTS oncokb.effects
(
    gene        varchar not null,
    alteration  varchar not null,
    effect      varchar not null,
    type        varchar not null,
    pmids       varchar[],
    abstracts   varchar[],
    version     varchar,
    last_update timestamp,
    unique (gene, alteration, effect, type, pmids, abstracts)
);

CREATE TABLE IF NOT EXISTS oncokb.descriptions
(
    gene        varchar not null,
    description varchar not null,
    type        varchar not null,
    version     varchar,
    last_update timestamp,
    unique (gene, type, description)
);

CREATE TABLE IF NOT EXISTS oncokb.drugs
(
    gene                     varchar not null,
    alteration               varchar not null,
    entity                   varchar not null,
    drug                     varchar not null,
    effect_of_drug           varchar,
    level_of_evidence        varchar not null,
    prescription_information varchar not null,
    evidence_text            varchar not null,
    pmids                    varchar[],
    abstracts                varchar[],
    version                  varchar,
    last_update              timestamp,
    unique (gene, alteration, entity, drug, effect_of_drug, level_of_evidence,
            prescription_information, evidence_text, pmids, abstracts)
);

-- overview table --
CREATE TABLE IF NOT EXISTS oncokb.overview
(
    export_id                UUID      not null PRIMARY KEY,
    export_number_of_genes   INTEGER   NOT NULL,
    export_number_of_drugs   INTEGER   NOT NULL,
    export_number_of_effects INTEGER   NOT NULL,
    export_date              timestamp not null,
    version                  varchar,
    last_update              timestamp,
    timestamp                timestamp DEFAULT current_timestamp
);