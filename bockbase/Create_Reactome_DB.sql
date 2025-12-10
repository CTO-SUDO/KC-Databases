SELECT 'CREATE DATABASE reactomedump'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'reactomedump')
\gexec

\c reactomedump

CREATE SCHEMA IF NOT EXISTS reactome;

-- overview table --
DROP TABLE IF EXISTS reactome.overview CASCADE;
CREATE TABLE IF NOT EXISTS reactome.overview
(
    export_id UUID not null PRIMARY KEY,
    export_number_of_pathways INTEGER NOT NULL,
    export_number_of_genes INTEGER NOT NULL,
    export_number_of_all_entries INTEGER NOT NULL,
    export_date timestamp not null,
    timestamp timestamp DEFAULT current_timestamp
);

-- actual reactome data --
DROP TABLE IF EXISTS reactome.pathway2gene CASCADE;
CREATE TABLE reactome.pathway2gene
(
    pathway_id   VARCHAR not null,
    pathway_name VARCHAR,
    gene_name    VARCHAR not null,
    PRIMARY KEY (pathway_id, gene_name),
    timestamp    timestamp DEFAULT current_timestamp
);

-- backup of reactome data --
DROP TABLE IF EXISTS reactome.pathway2gene_backup CASCADE;
CREATE TABLE reactome.pathway2gene_backup
(
    export_id    UUID    not null,
    pathway_id   VARCHAR not null,
    pathway_name VARCHAR,
    gene_name    VARCHAR not null,
    PRIMARY KEY (pathway_id, gene_name, export_id),
    timestamp    timestamp DEFAULT current_timestamp
);

create view reactome.newest_export(export_id) as
SELECT overview.export_id
FROM reactome.overview
ORDER BY overview.export_date DESC
LIMIT 1;

create view reactome.newest_export_with_data(export_id) as
SELECT overview.export_id
FROM reactome.overview
WHERE overview.export_number_of_pathways > 0
  AND overview.export_number_of_genes > 0
ORDER BY overview.export_date DESC
LIMIT 1;