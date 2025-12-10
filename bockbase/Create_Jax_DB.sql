SELECT 'CREATE DATABASE jaxdump'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'jaxdump')
\gexec

\c jaxdump

CREATE SCHEMA IF NOT EXISTS jax;

-- overview table --
CREATE TABLE IF NOT EXISTS jax.overview
(
    export_id                                         UUID      NOT NULL PRIMARY KEY,
    export_number_of_gene                             INTEGER,
    export_number_of_molecular_profile                INTEGER,
    export_number_of_variant                          INTEGER,
    export_number_of_transcript                       INTEGER,
    export_number_of_reference                        INTEGER,
    export_number_of_clinical_trial                   INTEGER,
    export_number_of_drug_class                       INTEGER,
    export_number_of_drug                             INTEGER,
    export_number_of_indication                       INTEGER,
    export_number_of_therapy                          INTEGER,
    export_number_of_efficacy_evidence                INTEGER,
    export_number_of_treatment_approach               INTEGER,
    export_number_of_global_therapy_approval_status   INTEGER,
    export_number_of_clinical_trial_indication        INTEGER,
    export_number_of_clinical_trial_therapy           INTEGER,
    export_number_of_drug_drug_class                  INTEGER,
    export_number_of_drug_therapy                     INTEGER,
    export_number_of_gene_fusion_partner              INTEGER,
    export_number_of_molecular_profile_clinical_trial INTEGER,
    export_number_of_molecular_profile_variant        INTEGER,
    export_number_of_reference_drug                   INTEGER,
    export_number_of_reference_efficacy_evidence      INTEGER,
    export_number_of_reference_gene                   INTEGER,
    export_number_of_reference_therapy                INTEGER,
    export_number_of_reference_treatment_approach     INTEGER,
    export_number_of_reference_variant                INTEGER,
    export_number_of_category_variant_membership      INTEGER,
    export_number_of_clinical_trial_location          INTEGER,
    export_number_of_clinical_trial_contact           INTEGER,
    export_date                                       timestamp NOT NULL,
    timestamp                                         timestamp DEFAULT current_timestamp
);

-- actual jax data --
CREATE TABLE IF NOT EXISTS jax.jax_gene
(
    id                   INTEGER NOT NULL,
    gene_symbol          VARCHAR NOT NULL,
    terms                VARCHAR NOT NULL,
    entrez_id            INTEGER,
    synonyms             VARCHAR NOT NULL,
    chromosome           VARCHAR,
    map_location         VARCHAR,
    description          VARCHAR NOT NULL,
    canonical_transcript VARCHAR,
    gene_role            VARCHAR,
    create_date          DATE    NOT NULL,
    update_date          DATE,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (gene_symbol)
);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile
(
    id           INTEGER NOT NULL,
    profile_name VARCHAR NOT NULL,
    create_date  DATE    NOT NULL,
    update_date  DATE,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (profile_name)
);

CREATE TABLE IF NOT EXISTS jax.jax_variant
(
    id                            INTEGER NOT NULL,
    variant                       VARCHAR,
    impact                        VARCHAR,
    protein_effect                VARCHAR,
    description                   VARCHAR NOT NULL,
    type                          VARCHAR,
    reference_transcript_id       VARCHAR,
    create_date                   DATE    NOT NULL,
    update_date                   DATE,
    gene_id                       INTEGER NOT NULL,
    identity_molecular_profile_id INTEGER,
    all_category_variant_paths    VARCHAR,
    timestamp                     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (gene_id, variant),
    FOREIGN KEY (gene_id) REFERENCES jax.jax_gene (id),
    FOREIGN KEY (identity_molecular_profile_id) REFERENCES jax.jax_molecular_profile (id)
);

CREATE TABLE IF NOT EXISTS jax.jax_transcript
(
    id               VARCHAR NOT NULL,
    transcript       VARCHAR NOT NULL,
    g_dna            VARCHAR NOT NULL,
    c_dna            VARCHAR NOT NULL,
    protein          VARCHAR NOT NULL,
    source_db        VARCHAR NOT NULL,
    ref_genome_build VARCHAR NOT NULL,
    gene_variant_id  INTEGER,
    timestamp        timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS jax.jax_reference
(
    id            INTEGER NOT NULL,
    pub_med_id    INTEGER,
    title         VARCHAR,
    url           VARCHAR,
    authors       VARCHAR,
    journal       VARCHAR,
    volume        VARCHAR,
    issue         VARCHAR,
    date          VARCHAR,
    abstract_text VARCHAR,
    year          INTEGER,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (pub_med_id, title, url)
);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial
(
    nct_id               VARCHAR NOT NULL,
    title                VARCHAR NOT NULL,
    phase                VARCHAR,
    recruitment          VARCHAR NOT NULL,
    gender               VARCHAR,
    variant_requirements VARCHAR,
    sponsors             VARCHAR,
    age                  VARCHAR,
    covered_countries    VARCHAR,
    update_date          DATE,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_drug_class
(
    id          INTEGER NOT NULL,
    drug_class  VARCHAR NOT NULL,
    create_date DATE    NOT NULL,
    timestamp   timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (drug_class)
);

CREATE TABLE IF NOT EXISTS jax.jax_drug
(
    id               INTEGER NOT NULL,
    drug_name        VARCHAR NOT NULL,
    trade_name       VARCHAR,
    synonyms         VARCHAR,
    description      VARCHAR,
    cas_registry_num VARCHAR,
    ncit_id          VARCHAR,
    timestamp        timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    UNIQUE (drug_name)
);

CREATE INDEX IF NOT EXISTS drug_name_idx ON jax.jax_drug (drug_name);
CREATE INDEX IF NOT EXISTS drug_synonym_idx ON jax.jax_drug (synonyms);

CREATE TABLE IF NOT EXISTS jax.jax_indication
(
    id         INTEGER NOT NULL,
    name       VARCHAR NOT NULL,
    source     VARCHAR NOT NULL,
    definition VARCHAR,
    term_id    VARCHAR,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS jax.jax_therapy
(
    id           INTEGER NOT NULL,
    therapy_name VARCHAR,
    synonyms     VARCHAR,
    description  VARCHAR NOT NULL,
    create_date  DATE    NOT NULL,
    update_date  DATE,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS jax.jax_efficacy_evidence
(
    id                          INTEGER NOT NULL,
    evidence_type               VARCHAR,
    efficacy_evidence           VARCHAR,
    response_type               VARCHAR NOT NULL,
    approval_status             VARCHAR,
    molecular_profile_id        INTEGER NOT NULL,
    indication_id               INTEGER NOT NULL,
    therapy_id                  INTEGER NOT NULL,
    amp_cap_asco_evidence_level VARCHAR NOT NULL,
    amp_cap_asco_inferred_tier  VARCHAR NOT NULL,
    timestamp                   timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (molecular_profile_id) REFERENCES jax.jax_molecular_profile (id),
    FOREIGN KEY (indication_id) REFERENCES jax.jax_indication (id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id)
);

CREATE INDEX IF NOT EXISTS efficacy_evidence_idx01 ON jax.jax_efficacy_evidence (molecular_profile_id);
CREATE INDEX IF NOT EXISTS efficacy_evidence_idx02 ON jax.jax_efficacy_evidence (indication_id);
CREATE INDEX IF NOT EXISTS efficacy_evidence_idx03 ON jax.jax_efficacy_evidence (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_treatment_approach
(
    id                   INTEGER NOT NULL,
    create_date          DATE    NOT NULL,
    update_date          DATE,
    molecular_profile_id INTEGER NOT NULL,
    drug_class_id        INTEGER,
    therapy_id           INTEGER,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (molecular_profile_id) REFERENCES jax.jax_molecular_profile (id),
    FOREIGN KEY (drug_class_id) REFERENCES jax.jax_drug_class (id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id)
);

CREATE INDEX IF NOT EXISTS treatment_approach_idx01 ON jax.jax_treatment_approach (molecular_profile_id);
CREATE INDEX IF NOT EXISTS treatment_approach_idx02 ON jax.jax_treatment_approach (drug_class_id);
CREATE INDEX IF NOT EXISTS treatment_approach_idx03 ON jax.jax_treatment_approach (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_global_therapy_approval_status
(
    id                   INTEGER NOT NULL,
    therapy_id           INTEGER not null,
    indication_id        INTEGER not null,
    molecular_profile_id INTEGER not null,
    approval_authority   VARCHAR NOT NULL,
    approval_status      VARCHAR,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (molecular_profile_id) REFERENCES jax.jax_molecular_profile (id),
    FOREIGN KEY (indication_id) REFERENCES jax.jax_indication (id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id)
);

CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx01 ON jax.jax_global_therapy_approval_status (molecular_profile_id);
CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx02 ON jax.jax_global_therapy_approval_status (indication_id);
CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx03 ON jax.jax_global_therapy_approval_status (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_indication
(
    nct_id        VARCHAR NOT NULL,
    indication_id INTEGER NOT NULL,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, indication_id),
    FOREIGN KEY (nct_id) REFERENCES jax.jax_clinical_trial (nct_id),
    FOREIGN KEY (indication_id) REFERENCES jax.jax_indication (id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_indication_idx01 ON jax.jax_clinical_trial_indication (nct_id);
CREATE INDEX IF NOT EXISTS clinical_trial_indication_idx02 ON jax.jax_clinical_trial_indication (indication_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_therapy
(
    nct_id     VARCHAR NOT NULL,
    therapy_id INTEGER NOT NULL,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, therapy_id),
    FOREIGN KEY (nct_id) REFERENCES jax.jax_clinical_trial (nct_id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_therapy_idx01 ON jax.jax_clinical_trial_therapy (nct_id);
CREATE INDEX IF NOT EXISTS clinical_trial_therapy_idx02 on jax.jax_clinical_trial_therapy (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_drug_drug_class
(
    drug_id       INTEGER NOT NULL,
    drug_class_id INTEGER NOT NULL,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (drug_id, drug_class_id),
    FOREIGN KEY (drug_id) REFERENCES jax.jax_drug (id),
    FOREIGN KEY (drug_class_id) REFERENCES jax.jax_drug_class (id)
);

CREATE INDEX IF NOT EXISTS drug_drug_class_idx01 ON jax.jax_drug_drug_class (drug_id);
CREATE INDEX IF NOT EXISTS drug_drug_class_idx02 ON jax.jax_drug_drug_class (drug_class_id);

CREATE TABLE IF NOT EXISTS jax.jax_drug_therapy
(
    drug_id    INTEGER NOT NULL,
    therapy_id INTEGER NOT NULL,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (therapy_id, drug_id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id),
    FOREIGN KEY (drug_id) REFERENCES jax.jax_drug (id)
);

CREATE INDEX IF NOT EXISTS drug_therapy_idx01 ON jax.jax_drug_therapy (therapy_id);
CREATE INDEX IF NOT EXISTS drug_therapy_idx02 ON jax.jax_drug_therapy (drug_id);

CREATE TABLE IF NOT EXISTS jax.jax_gene_fusion_partner
(
    variant_id      INTEGER             NOT NULL,
    partner_gene_id INTEGER             NOT NULL,
    sort_order      INTEGER   DEFAULT 1 NOT NULL,
    timestamp       timestamp DEFAULT current_timestamp,
    PRIMARY KEY (variant_id, partner_gene_id),
    FOREIGN KEY (variant_id) REFERENCES jax.jax_variant (id),
    FOREIGN KEY (partner_gene_id) REFERENCES jax.jax_gene (id)
);

CREATE INDEX IF NOT EXISTS gene_fusion_partner_fk02 ON jax.jax_gene_fusion_partner (partner_gene_id);
CREATE INDEX IF NOT EXISTS gene_fusion_partner_fk01 ON jax.jax_gene_fusion_partner (variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile_clinical_trial
(
    molecular_profile_id INTEGER NOT NULL,
    nct_id               VARCHAR NOT NULL,
    requirement_type     VARCHAR NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, molecular_profile_id),
    FOREIGN KEY (nct_id) REFERENCES jax.jax_clinical_trial (nct_id),
    FOREIGN KEY (molecular_profile_id) REFERENCES jax.jax_molecular_profile (id)
);

CREATE INDEX IF NOT EXISTS molecular_profile_clinical_trial_idx02 ON jax.jax_molecular_profile_clinical_trial (molecular_profile_id);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile_variant
(
    molecular_profile_id INTEGER NOT NULL,
    variant_id           INTEGER NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (molecular_profile_id, variant_id),
    FOREIGN KEY (molecular_profile_id) REFERENCES jax.jax_molecular_profile (id),
    FOREIGN KEY (variant_id) REFERENCES jax.jax_variant (id)
);

CREATE INDEX IF NOT EXISTS molecular_profile_variant_idx01 ON jax.jax_molecular_profile_variant (molecular_profile_id);
CREATE INDEX IF NOT EXISTS molecular_profile_variant_idx02 ON jax.jax_molecular_profile_variant (variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_drug
(
    reference_id INTEGER NOT NULL,
    drug_id      INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (drug_id, reference_id),
    FOREIGN KEY (drug_id) REFERENCES jax.jax_drug (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_drug_idx01 ON jax.jax_reference_drug (drug_id);
CREATE INDEX IF NOT EXISTS reference_drug_idx02 ON jax.jax_reference_drug (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_efficacy_evidence
(
    reference_id         INTEGER NOT NULL,
    efficacy_evidence_id INTEGER NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (efficacy_evidence_id, reference_id),
    FOREIGN KEY (efficacy_evidence_id) REFERENCES jax.jax_efficacy_evidence (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_efficacy_evidence_fk01 ON jax.jax_reference_efficacy_evidence (efficacy_evidence_id);
CREATE INDEX IF NOT EXISTS reference_efficacy_evidence_fk02 ON jax.jax_reference_efficacy_evidence (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_gene
(
    reference_id INTEGER NOT NULL,
    gene_id      INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (gene_id, reference_id),
    FOREIGN KEY (gene_id) REFERENCES jax.jax_gene (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_gene_idx01 ON jax.jax_reference_gene (gene_id);
CREATE INDEX IF NOT EXISTS reference_gene_idx02 ON jax.jax_reference_gene (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_therapy
(
    reference_id INTEGER NOT NULL,
    therapy_id   INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (therapy_id, reference_id),
    FOREIGN KEY (therapy_id) REFERENCES jax.jax_therapy (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_therapy_idx01 ON jax.jax_reference_therapy (therapy_id);
CREATE INDEX IF NOT EXISTS reference_therapy_idx02 ON jax.jax_reference_therapy (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_treatment_approach
(
    reference_id          INTEGER NOT NULL,
    treatment_approach_id INTEGER NOT NULL,
    timestamp             timestamp DEFAULT current_timestamp,
    PRIMARY KEY (treatment_approach_id, reference_id),
    FOREIGN KEY (treatment_approach_id) REFERENCES jax.jax_treatment_approach (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_treatment_approach_idx01 ON jax.jax_reference_treatment_approach (treatment_approach_id);
CREATE INDEX IF NOT EXISTS reference_treatment_approach_idx02 ON jax.jax_reference_treatment_approach (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_variant
(
    reference_id INTEGER NOT NULL,
    variant_id   INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (variant_id, reference_id),
    FOREIGN KEY (variant_id) REFERENCES jax.jax_variant (id),
    FOREIGN KEY (reference_id) REFERENCES jax.jax_reference (id)
);

CREATE INDEX IF NOT EXISTS reference_variant_idx01 ON jax.jax_reference_variant (variant_id);
CREATE INDEX IF NOT EXISTS reference_variant_idx02 ON jax.jax_reference_variant (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_category_variant_membership
(
    category_variant_id INTEGER NOT NULL,
    member_variant_id   INTEGER NOT NULL,
    type                VARCHAR NOT NULL,
    timestamp           timestamp DEFAULT current_timestamp,
    PRIMARY KEY (category_Variant_id, member_Variant_id),
    FOREIGN KEY (member_Variant_id) REFERENCES jax.jax_variant (id),
    FOREIGN KEY (category_Variant_id) REFERENCES jax.jax_variant (id)
);

CREATE INDEX IF NOT EXISTS category_variant_membership_idx01 ON jax.jax_category_variant_membership (member_Variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_location
(
    clinical_trial_location_id BIGINT,
    nct_id                     VARCHAR,
    city                       VARCHAR,
    country                    VARCHAR,
    facility                   VARCHAR,
    state                      VARCHAR,
    status                     VARCHAR,
    zip                        VARCHAR,
    timestamp                  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (clinical_trial_location_id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_location_nct_id_idx_01 ON jax.jax_clinical_trial_location (nct_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_contact
(
    email                      VARCHAR,
    name                       VARCHAR,
    phone                      VARCHAR,
    phone_ext                  VARCHAR,
    role                       VARCHAR,
    clinical_trial_location_id BIGINT,
    timestamp                  timestamp DEFAULT current_timestamp,
    FOREIGN KEY (clinical_trial_location_id) REFERENCES jax.jax_clinical_trial_location (clinical_trial_location_id)
);

-- backup of jax data --
CREATE TABLE IF NOT EXISTS jax.jax_gene_backup
(
    id                   INTEGER NOT NULL,
    export_id            UUID    NOT NULL,
    gene_symbol          VARCHAR NOT NULL,
    terms                VARCHAR NOT NULL,
    entrez_id            INTEGER,
    synonyms             VARCHAR NOT NULL,
    chromosome           VARCHAR,
    map_location         VARCHAR,
    description          VARCHAR NOT NULL,
    canonical_transcript VARCHAR,
    gene_role            VARCHAR,
    create_date          DATE    NOT NULL,
    update_date          DATE,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (gene_symbol, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile_backup
(
    id           INTEGER NOT NULL,
    export_id    UUID    NOT NULL,
    profile_name VARCHAR NOT NULL,
    create_date  DATE    NOT NULL,
    update_date  DATE,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (profile_name, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_transcript_backup
(
    id               VARCHAR NOT NULL,
    export_id        UUID    NOT NULL,
    transcript       VARCHAR NOT NULL,
    g_dna            VARCHAR NOT NULL,
    c_dna            VARCHAR NOT NULL,
    protein          VARCHAR NOT NULL,
    source_db        VARCHAR NOT NULL,
    ref_genome_build VARCHAR NOT NULL,
    gene_variant_id  INTEGER,
    timestamp        timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_variant_backup
(
    id                            INTEGER NOT NULL,
    export_id                     UUID    NOT NULL,
    variant                       VARCHAR,
    impact                        VARCHAR,
    protein_effect                VARCHAR,
    description                   VARCHAR NOT NULL,
    type                          VARCHAR,
    reference_transcript_id       VARCHAR,
    create_date                   DATE    NOT NULL,
    update_date                   DATE,
    gene_id                       INTEGER NOT NULL,
    identity_molecular_profile_id INTEGER,
    all_category_variant_paths    VARCHAR,
    timestamp                     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (gene_id, variant, export_id),
    FOREIGN KEY (gene_id, export_id) REFERENCES jax.jax_gene_backup (id, export_id),
    FOREIGN KEY (identity_molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_reference_backup
(
    id            INTEGER NOT NULL,
    export_id     UUID    NOT NULL,
    pub_med_id    INTEGER,
    title         VARCHAR,
    url           VARCHAR,
    authors       VARCHAR,
    journal       VARCHAR,
    volume        VARCHAR,
    issue         VARCHAR,
    date          VARCHAR,
    abstract_text VARCHAR,
    year          INTEGER,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (pub_med_id, title, url, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_backup
(
    nct_id               VARCHAR NOT NULL,
    export_id            UUID    NOT NULL,
    title                VARCHAR NOT NULL,
    phase                VARCHAR,
    recruitment          VARCHAR NOT NULL,
    gender               VARCHAR,
    variant_requirements VARCHAR,
    sponsors             VARCHAR,
    age                  VARCHAR,
    covered_countries    VARCHAR,
    update_date          DATE,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_drug_class_backup
(
    id          INTEGER NOT NULL,
    export_id   UUID    NOT NULL,
    drug_class  VARCHAR NOT NULL,
    create_date DATE    NOT NULL,
    timestamp   timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (drug_class, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_drug_backup
(
    id               INTEGER NOT NULL,
    export_id        UUID    NOT NULL,
    drug_name        VARCHAR NOT NULL,
    trade_name       VARCHAR,
    synonyms         VARCHAR,
    description      VARCHAR,
    cas_registry_num VARCHAR,
    ncit_id          VARCHAR,
    timestamp        timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    UNIQUE (drug_name, export_id)
);

CREATE INDEX IF NOT EXISTS drug_name_idx_backup ON jax.jax_drug_backup (drug_name);
CREATE INDEX IF NOT EXISTS drug_synonym_idx_backup ON jax.jax_drug_backup (synonyms);

CREATE TABLE IF NOT EXISTS jax.jax_indication_backup
(
    id         INTEGER NOT NULL,
    export_id  UUID    NOT NULL,
    name       VARCHAR NOT NULL,
    source     VARCHAR NOT NULL,
    definition VARCHAR,
    term_id    VARCHAR,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_therapy_backup
(
    id           INTEGER NOT NULL,
    export_id    UUID    NOT NULL,
    therapy_name VARCHAR,
    synonyms     VARCHAR,
    description  VARCHAR NOT NULL,
    create_date  DATE    NOT NULL,
    update_date  DATE,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id)
);

CREATE TABLE IF NOT EXISTS jax.jax_efficacy_evidence_backup
(
    id                          INTEGER NOT NULL,
    export_id                   UUID    NOT NULL,
    evidence_type               VARCHAR,
    efficacy_evidence           VARCHAR,
    response_type               VARCHAR NOT NULL,
    approval_status             VARCHAR,
    molecular_profile_id        INTEGER NOT NULL,
    indication_id               INTEGER NOT NULL,
    therapy_id                  INTEGER NOT NULL,
    amp_cap_asco_evidence_level VARCHAR NOT NULL,
    amp_cap_asco_inferred_tier  VARCHAR NOT NULL,
    timestamp                   timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    FOREIGN KEY (molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id),
    FOREIGN KEY (indication_id, export_id) REFERENCES jax.jax_indication_backup (id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS efficacy_evidence_idx01_backup ON jax.jax_efficacy_evidence_backup (molecular_profile_id);
CREATE INDEX IF NOT EXISTS efficacy_evidence_idx02_backup ON jax.jax_efficacy_evidence_backup (indication_id);
CREATE INDEX IF NOT EXISTS efficacy_evidence_idx03_backup ON jax.jax_efficacy_evidence_backup (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_treatment_approach_backup
(
    id                   INTEGER NOT NULL,
    export_id            UUID    NOT NULL,
    create_date          DATE    NOT NULL,
    update_date          DATE,
    molecular_profile_id INTEGER NOT NULL,
    drug_class_id        INTEGER,
    therapy_id           INTEGER,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    FOREIGN KEY (molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id),
    FOREIGN KEY (drug_class_id, export_id) REFERENCES jax.jax_drug_class_backup (id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS treatment_approach_idx01_backup ON jax.jax_treatment_approach_backup (molecular_profile_id);
CREATE INDEX IF NOT EXISTS treatment_approach_idx02_backup ON jax.jax_treatment_approach_backup (drug_class_id);
CREATE INDEX IF NOT EXISTS treatment_approach_idx03_backup ON jax.jax_treatment_approach_backup (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_global_therapy_approval_status_backup
(
    id                   INTEGER NOT NULL,
    export_id            UUID    NOT NULL,
    therapy_id           INTEGER not null,
    indication_id        INTEGER not null,
    molecular_profile_id INTEGER not null,
    approval_authority   VARCHAR NOT NULL,
    approval_status      VARCHAR,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (id, export_id),
    FOREIGN KEY (molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id),
    FOREIGN KEY (indication_id, export_id) REFERENCES jax.jax_indication_backup (id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx01_backup ON jax.jax_global_therapy_approval_status_backup (molecular_profile_id);
CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx02_backup ON jax.jax_global_therapy_approval_status_backup (indication_id);
CREATE INDEX IF NOT EXISTS global_therapy_approval_status_idx03_backup ON jax.jax_global_therapy_approval_status_backup (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_indication_backup
(
    export_id     UUID    NOT NULL,
    nct_id        VARCHAR NOT NULL,
    indication_id INTEGER NOT NULL,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, indication_id, export_id),
    FOREIGN KEY (nct_id, export_id) REFERENCES jax.jax_clinical_trial_backup (nct_id, export_id),
    FOREIGN KEY (indication_id, export_id) REFERENCES jax.jax_indication_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_indication_idx01_backup ON jax.jax_clinical_trial_indication_backup (nct_id);
CREATE INDEX IF NOT EXISTS clinical_trial_indication_idx02_backup ON jax.jax_clinical_trial_indication_backup (indication_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_therapy_backup
(
    export_id  UUID    NOT NULL,
    nct_id     VARCHAR NOT NULL,
    therapy_id INTEGER NOT NULL,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, therapy_id, export_id),
    FOREIGN KEY (nct_id, export_id) REFERENCES jax.jax_clinical_trial_backup (nct_id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_therapy_idx01_backup ON jax.jax_clinical_trial_therapy_backup (nct_id);
CREATE INDEX IF NOT EXISTS clinical_trial_therapy_idx02_backup on jax.jax_clinical_trial_therapy_backup (therapy_id);

CREATE TABLE IF NOT EXISTS jax.jax_drug_drug_class_backup
(
    export_id     UUID    NOT NULL,
    drug_id       INTEGER NOT NULL,
    drug_class_id INTEGER NOT NULL,
    timestamp     timestamp DEFAULT current_timestamp,
    PRIMARY KEY (drug_id, drug_class_id, export_id),
    FOREIGN KEY (drug_id, export_id) REFERENCES jax.jax_drug_backup (id, export_id),
    FOREIGN KEY (drug_class_id, export_id) REFERENCES jax.jax_drug_class_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS drug_drug_class_idx01_backup ON jax.jax_drug_drug_class_backup (drug_id);
CREATE INDEX IF NOT EXISTS drug_drug_class_idx02_backup ON jax.jax_drug_drug_class_backup (drug_class_id);

CREATE TABLE IF NOT EXISTS jax.jax_drug_therapy_backup
(
    export_id  UUID    NOT NULL,
    drug_id    INTEGER NOT NULL,
    therapy_id INTEGER NOT NULL,
    timestamp  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (therapy_id, drug_id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id),
    FOREIGN KEY (drug_id, export_id) REFERENCES jax.jax_drug_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS drug_therapy_idx01_backup ON jax.jax_drug_therapy_backup (therapy_id);
CREATE INDEX IF NOT EXISTS drug_therapy_idx02_backup ON jax.jax_drug_therapy_backup (drug_id);

CREATE TABLE IF NOT EXISTS jax.jax_gene_fusion_partner_backup
(
    export_id       UUID                NOT NULL,
    variant_id      INTEGER             NOT NULL,
    partner_gene_id INTEGER             NOT NULL,
    sort_order      INTEGER   DEFAULT 1 NOT NULL,
    timestamp       timestamp DEFAULT current_timestamp,
    PRIMARY KEY (variant_id, partner_gene_id, export_id),
    FOREIGN KEY (variant_id, export_id) REFERENCES jax.jax_variant_backup (id, export_id),
    FOREIGN KEY (partner_gene_id, export_id) REFERENCES jax.jax_gene_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS gene_fusion_partner_fk02_backup ON jax.jax_gene_fusion_partner_backup (partner_gene_id);
CREATE INDEX IF NOT EXISTS gene_fusion_partner_fk01_backup ON jax.jax_gene_fusion_partner_backup (variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile_clinical_trial_backup
(
    export_id            UUID    NOT NULL,
    molecular_profile_id INTEGER NOT NULL,
    nct_id               VARCHAR NOT NULL,
    requirement_type     VARCHAR NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (nct_id, molecular_profile_id, export_id),
    FOREIGN KEY (nct_id, export_id) REFERENCES jax.jax_clinical_trial_backup (nct_id, export_id),
    FOREIGN KEY (molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS molecular_profile_clinical_trial_idx02_backup ON jax.jax_molecular_profile_clinical_trial_backup (molecular_profile_id);

CREATE TABLE IF NOT EXISTS jax.jax_molecular_profile_variant_backup
(
    export_id            UUID    NOT NULL,
    molecular_profile_id INTEGER NOT NULL,
    variant_id           INTEGER NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (molecular_profile_id, variant_id, export_id),
    FOREIGN KEY (molecular_profile_id, export_id) REFERENCES jax.jax_molecular_profile_backup (id, export_id),
    FOREIGN KEY (variant_id, export_id) REFERENCES jax.jax_variant_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS molecular_profile_variant_idx01_backup ON jax.jax_molecular_profile_variant_backup (molecular_profile_id);
CREATE INDEX IF NOT EXISTS molecular_profile_variant_idx02_backup ON jax.jax_molecular_profile_variant_backup (variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_drug_backup
(
    export_id    UUID    NOT NULL,
    reference_id INTEGER NOT NULL,
    drug_id      INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (drug_id, reference_id, export_id),
    FOREIGN KEY (drug_id, export_id) REFERENCES jax.jax_drug_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_drug_idx01_backup ON jax.jax_reference_drug_backup (drug_id);
CREATE INDEX IF NOT EXISTS reference_drug_idx02_backup ON jax.jax_reference_drug_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_efficacy_evidence_backup
(
    export_id            UUID    NOT NULL,
    reference_id         INTEGER NOT NULL,
    efficacy_evidence_id INTEGER NOT NULL,
    timestamp            timestamp DEFAULT current_timestamp,
    PRIMARY KEY (efficacy_evidence_id, reference_id, export_id),
    FOREIGN KEY (efficacy_evidence_id, export_id) REFERENCES jax.jax_efficacy_evidence_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_efficacy_evidence_fk01_backup ON jax.jax_reference_efficacy_evidence_backup (efficacy_evidence_id);
CREATE INDEX IF NOT EXISTS reference_efficacy_evidence_fk02_backup ON jax.jax_reference_efficacy_evidence_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_gene_backup
(
    export_id    UUID    NOT NULL,
    reference_id INTEGER NOT NULL,
    gene_id      INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (gene_id, reference_id, export_id),
    FOREIGN KEY (gene_id, export_id) REFERENCES jax.jax_gene_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_gene_idx01_backup ON jax.jax_reference_gene_backup (gene_id);
CREATE INDEX IF NOT EXISTS reference_gene_idx02_backup ON jax.jax_reference_gene_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_therapy_backup
(
    export_id    UUID    NOT NULL,
    reference_id INTEGER NOT NULL,
    therapy_id   INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (therapy_id, reference_id, export_id),
    FOREIGN KEY (therapy_id, export_id) REFERENCES jax.jax_therapy_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_therapy_idx01_backup ON jax.jax_reference_therapy_backup (therapy_id);
CREATE INDEX IF NOT EXISTS reference_therapy_idx02_backup ON jax.jax_reference_therapy_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_treatment_approach_backup
(
    export_id             UUID    NOT NULL,
    reference_id          INTEGER NOT NULL,
    treatment_approach_id INTEGER NOT NULL,
    timestamp             timestamp DEFAULT current_timestamp,
    PRIMARY KEY (treatment_approach_id, reference_id, export_id),
    FOREIGN KEY (treatment_approach_id, export_id) REFERENCES jax.jax_treatment_approach_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_treatment_approach_idx01_backup ON jax.jax_reference_treatment_approach_backup (treatment_approach_id);
CREATE INDEX IF NOT EXISTS reference_treatment_approach_idx02_backup ON jax.jax_reference_treatment_approach_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_reference_variant_backup
(
    export_id    UUID    NOT NULL,
    reference_id INTEGER NOT NULL,
    variant_id   INTEGER NOT NULL,
    timestamp    timestamp DEFAULT current_timestamp,
    PRIMARY KEY (variant_id, reference_id, export_id),
    FOREIGN KEY (variant_id, export_id) REFERENCES jax.jax_variant_backup (id, export_id),
    FOREIGN KEY (reference_id, export_id) REFERENCES jax.jax_reference_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS reference_variant_idx01_backup ON jax.jax_reference_variant_backup (variant_id);
CREATE INDEX IF NOT EXISTS reference_variant_idx02_backup ON jax.jax_reference_variant_backup (reference_id);

CREATE TABLE IF NOT EXISTS jax.jax_category_variant_membership_backup
(
    export_id           UUID    NOT NULL,
    category_variant_id INTEGER NOT NULL,
    member_variant_id   INTEGER NOT NULL,
    type                VARCHAR NOT NULL,
    timestamp           timestamp DEFAULT current_timestamp,
    PRIMARY KEY (category_Variant_id, member_Variant_id, export_id),
    FOREIGN KEY (member_Variant_id, export_id) REFERENCES jax.jax_variant_backup (id, export_id),
    FOREIGN KEY (category_Variant_id, export_id) REFERENCES jax.jax_variant_backup (id, export_id)
);

CREATE INDEX IF NOT EXISTS category_variant_membership_idx01_backup ON jax.jax_category_variant_membership_backup (member_Variant_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_location_backup
(
    export_id                  UUID NOT NULL,
    clinical_trial_location_id BIGINT,
    nct_id                     VARCHAR,
    city                       VARCHAR,
    country                    VARCHAR,
    facility                   VARCHAR,
    state                      VARCHAR,
    status                     VARCHAR,
    zip                        VARCHAR,
    timestamp                  timestamp DEFAULT current_timestamp,
    PRIMARY KEY (clinical_trial_location_id, export_id)
);

CREATE INDEX IF NOT EXISTS clinical_trial_location_nct_id_idx_01_backup ON jax.jax_clinical_trial_location_backup (nct_id);

CREATE TABLE IF NOT EXISTS jax.jax_clinical_trial_contact_backup
(
    export_id                  UUID NOT NULL,
    email                      VARCHAR,
    name                       VARCHAR,
    phone                      VARCHAR,
    phone_ext                  VARCHAR,
    role                       VARCHAR,
    clinical_trial_location_id BIGINT,
    timestamp                  timestamp DEFAULT current_timestamp,
    FOREIGN KEY (clinical_trial_location_id, export_id) REFERENCES jax.jax_clinical_trial_location_backup (clinical_trial_location_id, export_id)
);

create view jax.newest_export(export_id) as
SELECT overview.export_id
FROM jax.overview
ORDER BY overview.export_date DESC
LIMIT 1;

create view jax.newest_export_with_data(export_id) as
SELECT overview.export_id
FROM jax.overview
WHERE overview.export_number_of_gene > 0
  AND overview.export_number_of_molecular_profile > 0
  AND overview.export_number_of_variant > 0
  AND overview.export_number_of_transcript > 0
  AND overview.export_number_of_reference > 0
  AND overview.export_number_of_clinical_trial > 0
  AND overview.export_number_of_drug_class > 0
  AND overview.export_number_of_drug > 0
  AND overview.export_number_of_indication > 0
  AND overview.export_number_of_therapy > 0
  AND overview.export_number_of_efficacy_evidence > 0
  AND overview.export_number_of_treatment_approach > 0
  AND overview.export_number_of_global_therapy_approval_status > 0
  AND overview.export_number_of_clinical_trial_indication > 0
  AND overview.export_number_of_clinical_trial_therapy > 0
  AND overview.export_number_of_drug_drug_class > 0
  AND overview.export_number_of_drug_therapy > 0
  AND overview.export_number_of_gene_fusion_partner > 0
  AND overview.export_number_of_molecular_profile_clinical_trial > 0
  AND overview.export_number_of_molecular_profile_variant > 0
  AND overview.export_number_of_reference_drug > 0
  AND overview.export_number_of_reference_efficacy_evidence > 0
  AND overview.export_number_of_reference_gene > 0
  AND overview.export_number_of_reference_therapy > 0
  AND overview.export_number_of_reference_treatment_approach > 0
  AND overview.export_number_of_reference_variant > 0
  AND overview.export_number_of_category_variant_membership > 0
  AND overview.export_number_of_clinical_trial_location > 0
  AND overview.export_number_of_clinical_trial_contact > 0
ORDER BY overview.export_date DESC
LIMIT 1;

DROP VIEW IF EXISTS jax.jax_gene_variant CASCADE;
CREATE VIEW jax.jax_gene_variant AS
(
SELECT DISTINCT *
FROM (SELECT DISTINCT CASE
                          WHEN (impact = 'fusion') AND (variant != 'fusion')
                              THEN split_part("variant", ' - ', 1)
                          ELSE g.gene_symbol END                                   AS gene1,
                      CASE
                          WHEN (impact = 'fusion') AND (variant != 'fusion')
                              THEN split_part("variant", ' - ', 2)
                          ELSE NULL END                                            AS gene2,
                      g.id                                                         AS gene_id,
                      CASE WHEN (impact = 'fusion') THEN 'fusion' ELSE variant END AS variant,
                      mpv.variant_id                                               AS variant_id,
                      mpv.molecular_profile_id                                     AS mol_profile_id,
                      g.create_date,
                      g.update_date
      FROM jax.jax_molecular_profile_variant mpv
               INNER JOIN jax.jax_variant v on mpv.variant_id = v.id
               INNER JOIN jax.jax_molecular_profile mp on mpv.molecular_profile_id = mp.id
               INNER JOIN jax.jax_gene g on v.gene_id = g.id) AS jax_summary_gene_variant
WHERE gene1 IS NOT NULL );

DROP VIEW IF EXISTS jax.jax_drug_informations;
CREATE VIEW jax.jax_drug_informations AS
(
SELECT DISTINCT *
FROM (SELECT DISTINCT molecular_profile_id            AS molecular_profile_id,
                      indication_id                   AS indication_id,
                      therapy_id                      AS therapy_id,
                      gv.gene1                        AS gene1,
                      gv.gene2                        AS gene2,
                      gv.variant                      AS alteration,
                      ji.name                         AS entity,
                      t.therapy_name                  AS drug,
                      response_type                   AS effect,
                      approval_status || ' (CKB-JAX)' AS level_of_evidence,
                      efficacy_evidence               AS evidence_text,
                      r.pub_med_id                    AS reference,
                      r.title                         AS title,
                      r.url                           AS url,
                      r.authors                       AS authors,
                      r.journal                       AS journal,
                      r.date                          AS publicationdate,
                      t.create_date,
                      t.update_date
      FROM jax.jax_efficacy_evidence ee
               INNER JOIN jax.jax_gene_variant gv on ee.molecular_profile_id = gv.mol_profile_id
               INNER JOIN jax.jax_indication ji on ee.indication_id = ji.id
               INNER JOIN jax.jax_therapy t on ee.therapy_id = t.id
               INNER JOIN jax.jax_reference_efficacy_evidence ree
                          on ee.id = ree.efficacy_evidence_id
               INNER JOIN jax.jax_reference r on ree.reference_id = r.id) AS jax_summary
WHERE gene1 IS NOT NULL );

DROP VIEW IF EXISTS jax.jax_effect_information CASCADE;
CREATE VIEW jax.jax_effect_information AS
(
SELECT DISTINCT 'Oncogenicity'                 AS type,
                split_part(gene_role, ' (', 1) AS effect,
                'Non-mutated'                  AS alteration,
                gene_symbol                    AS gene,
                null::integer                  AS variant_id,
                id                             AS gene_id,
                create_date,
                update_date
FROM jax.jax_gene
WHERE gene_role != 'Unknown'
UNION
SELECT DISTINCT 'Mutation Effect' AS type,
                protein_effect    AS effect,
                variant           AS alteration,
                gene_symbol       AS gene,
                v.id              AS variant_id,
                null::integer     AS gene_id,
                v.create_date,
                v.update_date
FROM jax.jax_variant AS v
         LEFT JOIN jax.jax_gene ON v.gene_id = jax_gene.id
WHERE protein_effect != ''
    );

DROP VIEW IF EXISTS jax.jax_effect_information_reference;
CREATE VIEW jax.jax_effect_information_reference AS
(
SELECT effect_gene.gene_id,
       variant_id,
       pub_med_id,
       title,
       url,
       authors,
       journal,
       abstract_text,
       date
FROM jax.jax_reference AS ref
         INNER JOIN jax.jax_reference_gene AS ref_g ON ref.id = ref_g.reference_id
         INNER JOIN jax.jax_effect_information AS effect_gene ON ref_g.gene_id = effect_gene.gene_id
UNION
SELECT gene_id,
       effect_variant.variant_id,
       pub_med_id,
       title,
       url,
       authors,
       journal,
       abstract_text,
       date
FROM jax.jax_reference AS ref
         INNER JOIN jax.jax_reference_variant AS ref_v ON ref.id = ref_v.reference_id
         INNER JOIN jax.jax_effect_information AS effect_variant
                    ON ref_v.variant_id = effect_variant.variant_id
    );

DROP VIEW IF EXISTS jax.jax_effects;
create view jax.jax_effects(effect) as
SELECT DISTINCT jax_gene.gene_role AS effect,
                create_date,
                update_date
FROM jax.jax_gene
UNION
SELECT DISTINCT jax_variant.protein_effect AS effect,
                create_date,
                update_date
FROM jax.jax_variant;