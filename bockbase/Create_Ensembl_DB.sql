SELECT 'CREATE DATABASE ensembldump'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'ensembldump')
\gexec

\c ensembldump

CREATE SCHEMA IF NOT EXISTS ensembl;

-- overview table --
CREATE TABLE IF NOT EXISTS ensembl.overview
(
    export_id                    UUID      not null PRIMARY KEY,
    export_number_of_transcripts INTEGER   NOT NULL,
    export_number_of_genes       INTEGER   NOT NULL,
    export_number_of_all_entries INTEGER   NOT NULL,
    export_date                  timestamp not null,
    timestamp                    timestamp DEFAULT current_timestamp
);;

-- actual ensembl data --
CREATE TABLE IF NOT EXISTS ensembl.ensembl_gene
(
    gene_name  VARCHAR,
    ensembl_id VARCHAR,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (ensembl_id),
    UNIQUE (ensembl_id)
);;

CREATE TABLE IF NOT EXISTS ensembl.ensembl_transcript
(
    transcript_id            VARCHAR,
    transcript_support_level INTEGER,
    bp_length                INTEGER,
    ensembl_id               VARCHAR,
    biotype                  VARCHAR,
    transcript_version       INTEGER,
    timestamp                timestamp DEFAULT current_timestamp,
    PRIMARY KEY (transcript_id),
    UNIQUE (transcript_id),
    FOREIGN KEY (ensembl_id) REFERENCES ensembl.ensembl_gene (ensembl_id)
);;

-- backup of ensembl data --
CREATE TABLE IF NOT EXISTS ensembl.ensembl_gene_backup
(
    export_id  UUID    not null,
    gene_name  VARCHAR,
    ensembl_id VARCHAR NOT NULL,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (export_id, ensembl_id),
    UNIQUE (ensembl_id, export_id)
);;

CREATE TABLE IF NOT EXISTS ensembl.ensembl_transcript_backup
(
    export_id                UUID not null,
    transcript_id            VARCHAR,
    transcript_support_level INTEGER,
    bp_length                INTEGER,
    ensembl_id               VARCHAR,
    biotype                  VARCHAR,
    transcript_version       INTEGER,
    timestamp                timestamp DEFAULT current_timestamp,
    PRIMARY KEY (transcript_id, export_id),
    UNIQUE (transcript_id, export_id),
    FOREIGN KEY (ensembl_id, export_id) REFERENCES ensembl.ensembl_gene_backup (ensembl_id, export_id)
);;

CREATE INDEX IF NOT EXISTS "gene_gene_name" ON ensembl.ensembl_gene (gene_name);;
CREATE INDEX IF NOT EXISTS "transcript_ensembl_id" ON ensembl.ensembl_transcript (ensembl_id);;

create view ensembl.newest_export(export_id) as
SELECT overview.export_id
FROM ensembl.overview
ORDER BY overview.export_date DESC
LIMIT 1;;

create view ensembl.newest_export_with_data(export_id) as
SELECT overview.export_id
FROM ensembl.overview
WHERE overview.export_number_of_transcripts > 0
  AND overview.export_number_of_genes > 0
ORDER BY overview.export_date DESC
LIMIT 1;;