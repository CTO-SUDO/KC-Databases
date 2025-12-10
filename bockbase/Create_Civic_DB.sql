SELECT 'CREATE DATABASE civicdump'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'civicdump')
\gexec

\c civicdump

CREATE SCHEMA IF NOT EXISTS civic;

CREATE TABLE IF NOT EXISTS civic.overview
(
    export_id                  uuid      not null
        constraint overview_pkey
            primary key,
    export_number_of_evidences integer   not null,
    export_number_of_genes     integer   not null,
    export_number_of_variants  integer   not null,
    export_date                timestamp not null,
    timestamp                  timestamp default CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS civic.civic_gene
(
    gene_civic_url   varchar,
    gene_name        varchar not null
        constraint civic_gene_pkey
            primary key,
    gene_entrez_id   varchar,
    gene_civic_id    varchar,
    gene_description varchar,
    last_review_date timestamp,
    timestamp        timestamp default CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS civic.civic_variant
(
    variant           varchar,
    variant_civic_id  varchar not null
        constraint civic_variant_pkey
            primary key,
    variant_civic_url varchar,
    gene_name         varchar
        constraint civic_variant_gene_name_fkey
            references civic.civic_gene,
    last_review_date  timestamp,
    timestamp         timestamp default CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS civic.civic_evidence
(
    gene_name             varchar,
    variant               varchar,
    variant_civic_id      varchar
        constraint civic_evidence_variant_civic_id_fkey
            references civic.civic_variant,
    evidence_id           varchar not null
        constraint civic_evidence_pkey
            primary key,
    evidence_url          varchar,
    drugs                 varchar,
    drug_interaction_type varchar,
    disease               varchar,
    evidence_level        varchar,
    evidence_type         varchar,
    evidence_direction    varchar,
    evidence_statement    varchar,
    variant_origin        varchar,
    clinical_significance varchar,
    citation_id           varchar,
    citation              varchar,
    citation_source       varchar,
    last_review_date      timestamp,
    timestamp             timestamp default CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS civic.civic_gene_backup
(
    gene_civic_url   varchar,
    gene_name        varchar not null,
    export_id        uuid    not null,
    gene_entrez_id   varchar,
    gene_civic_id    varchar,
    gene_description varchar,
    last_review_date timestamp,
    timestamp        timestamp default CURRENT_TIMESTAMP,
    constraint civic_gene_backup_pkey
        primary key (export_id, gene_name),
    constraint civic_gene_backup_gene_name_export_id_key
        unique (gene_name, export_id)
);

CREATE TABLE IF NOT EXISTS civic.civic_variant_backup
(
    variant           varchar,
    export_id         uuid    not null,
    variant_civic_id  varchar not null,
    variant_civic_url varchar,
    gene_name         varchar,
    last_review_date  timestamp,
    timestamp         timestamp default CURRENT_TIMESTAMP,
    constraint civic_variant_backup_pkey
        primary key (variant_civic_id, export_id),
    constraint civic_variant_backup_gene_name_export_id_fkey
        foreign key (gene_name, export_id) references civic.civic_gene_backup (gene_name, export_id)
);

CREATE TABLE IF NOT EXISTS civic.civic_evidence_backup
(
    gene_name             varchar,
    export_id             uuid    not null,
    variant               varchar,
    variant_civic_id      varchar,
    evidence_id           varchar not null,
    evidence_url          varchar,
    drugs                 varchar,
    drug_interaction_type varchar,
    disease               varchar,
    evidence_level        varchar,
    evidence_type         varchar,
    evidence_direction    varchar,
    evidence_statement    varchar,
    variant_origin        varchar,
    clinical_significance varchar,
    citation_id           varchar,
    citation              varchar,
    citation_source       varchar,
    last_review_date      timestamp,
    timestamp             timestamp default CURRENT_TIMESTAMP,
    constraint civic_evidence_backup_pkey
        primary key (evidence_id, export_id),
    constraint civic_evidence_backup_variant_civic_id_export_id_fkey
        foreign key (variant_civic_id, export_id) references civic.civic_variant_backup
);

create view civic.civic_data_view
            (gene_name, variant, drugs, evidence_level, drug_interaction_type,
             clinical_significance, disease, evidence_statement, citation_id, citation_source,
             citation, gene_civic_url, gene_entrez_id, gene_civic_id, gene_description,
             last_review_date)
as
SELECT DISTINCT ce.gene_name,
                ce.variant,
                ce.drugs,
                ce.evidence_level,
                ce.drug_interaction_type,
                ce.clinical_significance,
                ce.disease,
                ce.evidence_statement,
                ce.citation_id,
                ce.citation_source,
                ce.citation,
                cg.gene_civic_url,
                cg.gene_entrez_id,
                cg.gene_civic_id,
                cg.gene_description,
                ce.last_review_date
FROM civic.civic_evidence ce
         LEFT JOIN civic.civic_gene cg ON ce.gene_name::text = cg.gene_name::text
WHERE ce.drugs IS NOT NULL;

create view civic.newest_export(export_id) as
SELECT overview.export_id
FROM civic.overview
ORDER BY overview.export_date DESC
LIMIT 1;

create view civic.newest_export_with_data(export_id) as
SELECT overview.export_id
FROM civic.overview
WHERE overview.export_number_of_evidences > 0
  AND overview.export_number_of_genes > 0
  AND overview.export_number_of_variants > 0
ORDER BY overview.export_date DESC
LIMIT 1;