SELECT 'CREATE DATABASE kc' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'kc')\gexec

\c kc

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
ALTER EXTENSION "uuid-ossp" SET SCHEMA public;

CREATE SCHEMA IF NOT EXISTS mtb;


-- MTB --
CREATE TABLE IF NOT EXISTS mtb.mtb(
                                      mtb_id uuid not null,
                                      mtb_date date,
                                      mtb_state varchar,
                                      timestamp timestamp not null default CURRENT_TIMESTAMP,
                                      PRIMARY KEY(mtb_id),
                                      UNIQUE (mtb_id)
);

CREATE TABLE IF NOT EXISTS mtb.participant(
                                              participant_id uuid not null,
                                              participant_first_name varchar,
                                              participant_last_name varchar,
                                              participant_title varchar,
                                              participant_site varchar,
                                              participant_profession varchar,
                                              participant_institute varchar,
                                              participant_guest boolean,
                                              participant_active boolean not null DEFAULT true,
                                              timestamp timestamp not null default CURRENT_TIMESTAMP,
                                              PRIMARY KEY(participant_id),
                                              UNIQUE (participant_id)
);

CREATE TABLE IF NOT EXISTS mtb.participant_in_mtb(
                                                     participant_id uuid not null,
                                                     mtb_id uuid not null,
                                                     timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                     PRIMARY KEY(participant_id,mtb_id),
                                                     UNIQUE (participant_id,mtb_id),
                                                     FOREIGN KEY (participant_id) REFERENCES mtb.participant (participant_id) on delete cascade ,
                                                     FOREIGN KEY (mtb_id) REFERENCES mtb.mtb (mtb_id) on delete cascade
);

CREATE TABLE IF NOT EXISTS mtb.mtb_patient(
                                              pid varchar not null,
                                              applicant varchar,
                                              timestamp timestamp not null default CURRENT_TIMESTAMP,
                                              PRIMARY KEY(pid),
                                              UNIQUE (pid)
);

CREATE TABLE IF NOT EXISTS mtb.patient_in_mtb(
                                                 pid varchar not null,
                                                 mtb_id uuid not null,
                                                 timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                 PRIMARY KEY(pid,mtb_id),
                                                 UNIQUE (pid,mtb_id),
                                                 FOREIGN KEY (pid) REFERENCES mtb.mtb_patient (pid) on delete cascade,
                                                 FOREIGN KEY (mtb_id) REFERENCES mtb.mtb (mtb_id) on delete cascade
);

DROP VIEW IF EXISTS mtb.patients_with_mtbs CASCADE;
CREATE VIEW mtb.patients_with_mtbs AS (
                                      SELECT DISTINCT
                                          t.mtb_id AS mtb_id,
                                          p.pid    AS pid,
                                          applicant,
                                          mtb_date ,
                                          mtb_state
                                      FROM mtb.patient_in_mtb AS pt
                                               LEFT JOIN mtb.mtb_patient AS p ON pt.pid = p.pid
                                               LEFT JOIN mtb.mtb AS t ON pt.mtb_id = t.mtb_id
                                          );

DROP VIEW IF EXISTS mtb.participant_with_mtbs;
CREATE VIEW mtb.participant_with_mtbs AS (
                                         SELECT DISTINCT
                                             t.mtb_id AS mtb_id,
                                             p.participant_id    AS participant_id,
                                             participant_first_name,
                                             participant_last_name,
                                             participant_title,
                                             participant_site,
                                             participant_profession,
                                             participant_institute,
                                             participant_guest,
                                             participant_active
                                         FROM mtb.participant AS p
                                                  LEFT JOIN mtb.participant_in_mtb AS pt ON pt.participant_id = p.participant_id
                                                  LEFT JOIN mtb.mtb AS t ON pt.mtb_id = t.mtb_id
                                             );

CREATE SCHEMA IF NOT EXISTS "kc_comments";

-- Comments --
CREATE TABLE IF NOT EXISTS kc_comments.comment (
                                                   pid varchar not null,
                                                   comment_id uuid not null constraint comment_pk primary key DEFAULT uuid_generate_v4(),
                                                   parent_comment_id  uuid constraint comment_comment_fk references kc_comments.comment (comment_id)  on delete cascade,
                                                   comment_user  varchar not null,
                                                   title  varchar not null,
                                                   comment  varchar not null,
                                                   keywords  varchar[],
                                                   date timestamp not null,
                                                   timestamp timestamp not null default CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS  kc_comments.file (
                                                 file_id uuid not null constraint file_pk primary key DEFAULT uuid_generate_v4(),
                                                 comment_id  uuid constraint file_comment_fk references kc_comments.comment (comment_id)  on delete cascade,
                                                 file_size  bigint not null,
                                                 file_type  varchar not null,
                                                 file_name  varchar not null,
                                                 file_file  bytea not null,
                                                 file_date timestamp not null,
                                                 timestamp timestamp not null default CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS comment_id_index ON kc_comments.file(comment_id);

CREATE TABLE IF NOT EXISTS kc_comments.comment_mail_groups (
                                                               id uuid not null constraint comment_mail_groups_pk primary key DEFAULT uuid_generate_v4(),
                                                               name varchar(1024) not null ,
                                                               email  varchar(1024) not null,
                                                               color_code varchar(64)
);

CREATE TABLE IF NOT EXISTS kc_comments.comment_mail_group_in_comment (
                                                                         comment_id uuid not null constraint comment_mail_group_in_comment_comment_fk REFERENCES kc_comments.comment (comment_id)  on delete cascade,
                                                                         comment_mail_group_id uuid not null constraint comment_mail_group_in_comment_comment_mail_group_fk REFERENCES kc_comments.comment_mail_groups (id)  on delete cascade,
                                                                         PRIMARY KEY (comment_id,comment_mail_group_id)
);

CREATE SCHEMA IF NOT EXISTS kc;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
ALTER EXTENSION "uuid-ossp" SET SCHEMA public;
CREATE EXTENSION IF NOT EXISTS "citext";
ALTER EXTENSION "citext" SET SCHEMA public;

-- Function to make each entry in an array unique --
create or replace function array_unique(arr anyarray)
    returns anyarray as $body$
select array( select distinct unnest($1) )
$body$ language 'sql';

create OR replace function get_variant_pattern() returns character varying
    language plpgsql
as
$$
declare
begin
    return
        '(((p\.)|^|\s|\()[VADEGFLSYCWPHQRIMTNK]\d+[VADEGFLSYCWPHQRIMTNKX\*]?((del\w*)|(fs(\*\d*)?)|(ins\w*)|(dup\w*))?($|\s|\)))|(^[Rr][Ss]\d+$)|(((c\.)|^|\s|\()[TAGC]\d+([TAGC]|(\*)|(del\w*)|(fs(\*\d*)?)|(ins\w*)|(dup\w*))?($|\s|\)))|(((c\.)|^|\s|\()(\d+[+-]?)?\d+[TAGC]>([TAGC]|(\*))((del\w*)|(fs(\*\d*)?)|(ins\w*)|(dup\w*))?($|\s|\)))|(((p\.)|^|\s|\()[VADEGFLSYCWPHQRIMTNK]\d+_[VADEGFLSYCWPHQRIMTNK]\d+?((delins\w*)(del\w*)|(ins\w*)|(dup\w*))?[VADEGFLSYCWPHQRIMTNK]*($|\s|\)))|(((p\.)|^|\s|\()((Val)|(Ala)|(Asp)|(Glu)|(Gly)|(Phe)|(Leu)|(Ser)|(Tyr)|(Cys)|(Trp)|(Pro)|(His)|(Gln)|(Arg)|(Ile)|(Met)|(Thr)|(Asn)|(Lys))\d+((Val)|(Ala)|(Asp)|(Glu)|(Gly)|(Phe)|(Leu)|(Ser)|(Tyr)|(Cys)|(Trp)|(Pro)|(His)|(Gln)|(Arg)|(Ile)|(Met)|(Thr)|(Asn)|(Lys)|\*)?((del\w*)|(fs(\*\d*)?)|(ins\w*)|(dup\w*))?($|\s|\)))'
    ;
end;
$$;

CREATE OR REPLACE FUNCTION array_sort (ANYARRAY)
    RETURNS ANYARRAY LANGUAGE SQL
AS $$
SELECT ARRAY(SELECT unnest($1) ORDER BY 1)
$$;

CREATE OR REPLACE FUNCTION array_diff(array1 anyarray, array2 anyarray)
    RETURNS anyarray
    language plpgsql
AS
$$
begin
    IF array1 IS NULL THEN
        RETURN array2;
    ELSEIF array2 IS NULL THEN RETURN array1;
    ELSE
        return array(
                select unnest(array1) except select unnest(array2)
                UNION
                select unnest(array2) except select unnest(array1)
            );
    END IF;
end;
$$;


CREATE OR REPLACE FUNCTION hla_typing_na(excluded anyarray)
    RETURNS jsonb
    language plpgsql
AS
$$
begin
    IF excluded IS NOT NULL AND array_length(excluded,1) > 0 THEN
        return jsonb_strip_nulls(jsonb_object_agg(t, ARRAY['N/A','N/A'] ))
            from unnest(excluded) AS  t ;
    ELSE RETURN NULL;
    END IF;
end;
$$;

-- IBM History Table --
CREATE TABLE IF NOT EXISTS kc.ibm_additional_information_history(
                                                                    id UUID not null,
                                                                    biomarker_id UUID not null,
                                                                    pid varchar  not null,
                                                                    sample varchar  not null,
                                                                    info varchar,
                                                                    comment varchar,
                                                                    "user" varchar,
                                                                    date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE INDEX IF NOT EXISTS ibm_additional_information_history_pid_index    ON kc.ibm_additional_information_history (pid);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_additional_information_history_unique_index ON kc.ibm_additional_information_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_entity_history(
                                                    id UUID not null,
                                                    biomarker_id UUID not null,
                                                    pid varchar  not null,
                                                    sample varchar  not null,
                                                    entity varchar,
                                                    comment varchar,
                                                    "user" varchar,
                                                    date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_entity_history_unique_index ON kc.ibm_entity_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_rna_quality_history(
                                                     id UUID not null,
                                                     biomarker_id UUID not null,
                                                     pid varchar  not null,
                                                     sample varchar  not null,
                                                     quality varchar,
                                                     "comment" varchar,
                                                     "user" varchar,
                                                     warning boolean,
                                                     warning_text varchar,
                                                     warning_comment varchar,
                                                     "date"  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_rna_quality_history_unique_index ON kc.ibm_rna_quality_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_mutational_load_history(
                                                             id UUID not null,
                                                             biomarker_id UUID not null,
                                                             pid varchar  not null,
                                                             sample varchar  not null,
                                                             count_snvs integer,
                                                             count_indels integer,
                                                             tmb numeric, tmbhigh numeric,
                                                             count_snvs_available boolean,
                                                             count_indels_available boolean,
                                                             tmb_available boolean,
                                                             tmbhigh_available boolean,
                                                             comment varchar,
                                                             "user" varchar,
                                                             date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_mutational_load_history_unique_index ON kc.ibm_mutational_load_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_hrd_lst_tai_history(
                                                         id UUID not null,
                                                         biomarker_id UUID not null,
                                                         pid varchar  not null,
                                                         sample varchar  not null,
                                                         hrd integer,
                                                         lst integer,
                                                         tai integer,
                                                         hrd_available boolean,
                                                         lst_available boolean,
                                                         tai_available boolean,
                                                         comment varchar,
                                                         "user" varchar,
                                                         hrd_warning boolean,
                                                         lst_warning boolean,
                                                         tai_warning boolean,
                                                         hrd_warning_text varchar,
                                                         lst_warning_text varchar,
                                                         tai_warning_text varchar,
                                                         hrd_warning_comment varchar,
                                                         lst_warning_comment varchar,
                                                         tai_warning_comment varchar,
                                                         date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_hrd_lst_tai_history_unique_index ON kc.ibm_hrd_lst_tai_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_msi_history(
                                                 id UUID not null,
                                                 biomarker_id UUID not null,
                                                 pid varchar  not null,
                                                 sample varchar  not null,
                                                 msi numeric,
                                                 msi_available boolean,
                                                 comment varchar,
                                                 "user" varchar,
                                                 warning boolean,
                                                 warning_text varchar,
                                                 warning_comment varchar,
                                                 date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_msi_history_unique_index ON kc.ibm_msi_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_purity_history(
                                                    id UUID not null,
                                                    biomarker_id UUID not null,
                                                    pid varchar  not null,
                                                    sample varchar  not null,
                                                    purity integer,
                                                    available boolean,
                                                    comment varchar,
                                                    "user" varchar,
                                                    warning boolean,
                                                    warning_text varchar,
                                                    warning_comment varchar,
                                                    date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_purity_history_unique_index ON kc.ibm_purity_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_ploidy_history(
                                                    id UUID not null,
                                                    biomarker_id UUID not null,
                                                    pid varchar  not null,
                                                    sample varchar  not null,
                                                    ploidy integer,
                                                    available boolean,
                                                    comment varchar,
                                                    "user" varchar,
                                                    warning boolean,
                                                    warning_text varchar,
                                                    warning_comment varchar,
                                                    date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_ploidy_history_unique_index ON kc.ibm_ploidy_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_basket_history(
                                                    id UUID not null,
                                                    biomarker_id UUID not null,
                                                    pid varchar  not null,
                                                    sample varchar  not null,
                                                    mtor varchar[],
                                                    dnarepair varchar[],
                                                    rtk varchar[],
                                                    ras varchar[],
                                                    developmental varchar[],
                                                    immunotherapy varchar[],
                                                    cellcycle varchar[],
                                                    other varchar[],
                                                    comment varchar,
                                                    "user" varchar,
                                                    date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_basket_history_unique_index ON kc.ibm_basket_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_top_art_history(
                                                     id UUID not null,
                                                     biomarker_id UUID not null,
                                                     pid varchar  not null,
                                                     sample varchar  not null,
                                                     signatures varchar[],
                                                     signatures_score integer,
                                                     somatic varchar[],
                                                     somatic_score integer,
                                                     germline varchar[],
                                                     germline_score integer,
                                                     hrd integer,
                                                     lst integer,
                                                     tai integer,
                                                     hrd_available boolean,
                                                     lst_available boolean,
                                                     tai_available boolean,
                                                     hrd_lst_score integer,
                                                     signatures_score_available boolean,
                                                     somatic_score_available boolean,
                                                     germline_score_available boolean,
                                                     hrd_lst_score_available boolean,
                                                     comment varchar,
                                                     "user" varchar,
                                                     date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_top_art_history_unique_index ON kc.ibm_top_art_history (id, date);

CREATE TABLE IF NOT EXISTS kc.ibm_altscore_history(
                                                      id UUID not null,
                                                      biomarker_id UUID not null,
                                                      pid varchar  not null,
                                                      sample varchar  not null,
                                                      altscore numeric,
                                                      telomerecontent numeric,
                                                      telomerecontent_available boolean,
                                                      altscore_available boolean,
                                                      comment varchar,
                                                      "user" varchar,
                                                      date  timestamp default CURRENT_TIMESTAMP not null
);
CREATE UNIQUE INDEX IF NOT EXISTS ibm_altscore_history_unique_index ON kc.ibm_altscore_history (id, date);

-- KC --
CREATE TABLE IF NOT EXISTS kc.kc_log(
                                        text varchar,
                                        exception varchar,
                                        timestamp timestamp DEFAULT current_timestamp
);

-- Overview for all biomarker with the common information.
CREATE TABLE IF NOT EXISTS kc.biomarker(
                                           biomarker_version integer not null default 0,
                                            biomarker_id uuid not null,
                                            pid varchar(32) not null,
                                            sample varchar(64),
                                            type varchar(32) not null, -- Integrated, Molecular, Clinical, ...
                                            sub_type varchar(64) not null, -- Custom, Altscore, Ploidy, Basket, Indel, CNV, ...
                                            biomarker_group varchar(256) not null, -- Genename, Biomarker Profile, Quality Parameter...
                                            biomarker varchar(256) not null,
                                            biomarker_data_id uuid,
                                           biomarker_data_version integer not null default 0,
                                            validated boolean, -- NULL, true, false
                                            validation_user varchar(32),
                                           validation_date timestamp,
                                            message_type varchar(32), -- Info, Warning, Alert
                                            message_text varchar(256),
                                            selected boolean,
                                            state varchar(16) not null default 'NEW', -- New, Edited, Outdated, Backuped
                                            comment varchar(4048),
                                            entry_user varchar(32) not null,
                                            entry_date timestamp not null default CURRENT_TIMESTAMP,
                                            PRIMARY KEY(biomarker_id,biomarker_version),
                                            UNIQUE (biomarker_id,biomarker_version)
);
CREATE INDEX IF NOT EXISTS biomarker_id_index ON kc.biomarker (biomarker_id);
CREATE INDEX IF NOT EXISTS biomarker_pid_index ON kc.biomarker (pid);
CREATE INDEX IF NOT EXISTS biomarker_sample_index ON kc.biomarker (sample);
CREATE INDEX IF NOT EXISTS biomarker_type_index ON kc.biomarker (type);
CREATE INDEX IF NOT EXISTS biomarker_combined_index ON kc.biomarker (pid, sample, type);

-- Biomarker data is the concrete JSONB data of a biomarker containing every parameter of the biomarker as object
-- There should be a biomarker_data table for every biomarker type

CREATE TABLE IF NOT EXISTS kc.pharmacogenomic_biomarker_data(
                                                         biomarker_data_id uuid not null,
                                                         biomarker_data_data jsonb not null,
                                                         biomarker_data_version integer,
                                                         entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                         PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                         UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.molecular_biomarker_data(
                                                           biomarker_data_id uuid not null,
                                                           biomarker_data_data jsonb not null,
                                                           biomarker_data_version integer,
                                                           entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                           PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                           UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.integrated_biomarker_data(
                                                            biomarker_data_id uuid not null,
                                                            biomarker_data_data jsonb not null,
                                                            biomarker_data_version integer,
                                                            entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                            PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                            UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.other_biomarker_data(
                                                            biomarker_data_id uuid not null,
                                                            biomarker_data_data jsonb not null,
                                                            biomarker_data_version integer,
                                                            entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                            PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                            UNIQUE (biomarker_data_id,biomarker_data_version)
);

-- History table for edited data
CREATE TABLE IF NOT EXISTS kc.biomarker_history(
                                                    biomarker_version integer not null,
                                                    biomarker_id uuid not null,
                                                    pid varchar(32) not null,
                                                    sample varchar(32),
                                                    type varchar(32) not null, -- Integrated, Molecular, Clinical, ...
                                                    sub_type varchar(64) not null, -- Custom, Altscore, Ploidy, Basket, Indel, CNV, ...
                                                    biomarker_group varchar(256) not null, -- Genename, Biomarker Profile, Quality Parameter...
                                                    biomarker_data_id uuid,
                                                    biomarker_data_version integer,
                                                    biomarker varchar(256) not null,
                                                    validated boolean, -- NULL, true, false
                                                    validation_user varchar(32),
                                                    validation_date timestamp,
                                                    message_type varchar(32), -- Info, Warning, Alert
                                                    message_text varchar(256),
                                                    selected boolean,
                                                    state varchar(16) not null default 'NEW', -- New, Edited, Outdated, Backuped
                                                    comment varchar(4048),
                                                    entry_user varchar(32) not null,
                                                    entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                    PRIMARY KEY(biomarker_id,biomarker_version),
                                                    UNIQUE (biomarker_id,biomarker_version)
);
CREATE INDEX IF NOT EXISTS biomarker_history_biomarker_id_index ON kc.biomarker_history (biomarker_id);

CREATE TABLE IF NOT EXISTS kc.pharmacogenomic_biomarker_data_history(
                                                                 biomarker_data_id uuid not null,
                                                                 biomarker_data_data jsonb not null,
                                                                 biomarker_data_version integer not null,
                                                                 entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                                 PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                                 UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.molecular_biomarker_data_history(
                                                                   biomarker_data_id uuid not null,
                                                                   biomarker_data_data jsonb not null,
                                                                   biomarker_data_version integer not null,
                                                                   entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                                   PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                                   UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.integrated_biomarker_data_history(
                                                                    biomarker_data_id uuid not null,
                                                                    biomarker_data_data jsonb not null,
                                                                    biomarker_data_version integer not null,
                                                                    entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                                    PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                                    UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.other_biomarker_data_history(
                                                                    biomarker_data_id uuid not null,
                                                                    biomarker_data_data jsonb not null,
                                                                    biomarker_data_version integer not null,
                                                                    entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                                    PRIMARY KEY (biomarker_data_id,biomarker_data_version),
                                                                    UNIQUE (biomarker_data_id,biomarker_data_version)
);

CREATE TABLE IF NOT EXISTS kc.biomarker_discussion(
                                                   discussion_id uuid not null,
                                                   biomarker_id uuid not null,
                                                   entry varchar(4048),
                                                   entry_user varchar(32) not null,
                                                   entry_date timestamp not null default CURRENT_TIMESTAMP,
                                                   PRIMARY KEY (discussion_id),
                                                   UNIQUE (discussion_id)
                                                   );
CREATE INDEX IF NOT EXISTS biomarker_discussion_biomarker_id_index ON kc.biomarker_discussion (biomarker_id);

CREATE TABLE IF NOT EXISTS kc.patients(
                                          pid varchar(32) unique not null,
                                          gender varchar(16),
                                          first_name varchar(64),
                                          last_name varchar(64),
                                          birthdate date,
                                          site varchar(128),
                                          applicant varchar(128),
                                          entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                          state varchar(64) NOT NULL DEFAULT 'Load',
                                          PRIMARY KEY (pid)
);
CREATE INDEX IF NOT EXISTS patients_state_index ON kc.patients (state);

DROP VIEW IF EXISTS kc.pids CASCADE;
CREATE VIEW kc.pids AS (
SELECT pid FROM kc.patients AS patient WHERE state = 'Load'
    );

CREATE TABLE IF NOT EXISTS kc.samples
(
    sample varchar(64) unique not null,
    pid varchar(32) not null,
    sequencing varchar(64),
    sequenced boolean,
    documentation_date timestamp ,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    PRIMARY KEY (sample),
    FOREIGN KEY (pid) REFERENCES kc.patients(pid)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS samples_pid_index ON kc.samples (pid);

CREATE TABLE IF NOT EXISTS kc.clinical_parameter
(
    id uuid unique not null,
    pid varchar(32) not null,
    type varchar(32),
    value varchar(256),
    sample varchar(64),
    documentation_date timestamp ,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES kc.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS clinical_parameter_pid_index ON kc.clinical_parameter (pid);
CREATE INDEX IF NOT EXISTS clinical_parameter_sample_index ON kc.clinical_parameter (sample);

CREATE TABLE IF NOT EXISTS kc.diagnosis
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    sample varchar(64),
    diagnosis varchar(256),
    diagnosis_type varchar(32),
    diagnosis_value varchar(256),
    entity varchar(256),
    documentation_date timestamp,
    entry_date timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS diagnosis_pid_index ON kc.diagnosis (pid);
CREATE INDEX IF NOT EXISTS clinical_parameter_sample_index ON kc.clinical_parameter (sample);

CREATE TABLE IF NOT EXISTS kc.lesion
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    lesion varchar(256),
    lesion_type varchar(256),
    sample varchar(64),
    documentation_date timestamp,
    entry_date timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS lesion_pid_index ON kc.lesion (pid);
CREATE INDEX IF NOT EXISTS lesion_sample_index ON kc.lesion (sample);

-- all morphologies --
CREATE TABLE IF NOT EXISTS kc.morphology
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    morphology_type varchar(32),
    morphology_value varchar(256),
    tumor_content varchar(256),
    grading varchar(256),
    sample varchar(64),
    documentation_date timestamp,
    entry_date timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS morphology_pid_index ON kc.morphology (pid);
CREATE INDEX IF NOT EXISTS morphology_sample_index ON kc.morphology (sample);

-- all therapies --
CREATE TABLE IF NOT EXISTS kc.therapy
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    therapy varchar(256),
    therapy_start timestamp,
    therapy_end timestamp,
    sample varchar(64),
    cycles varchar(256),
    response varchar(256),
    best_response varchar(256),
    best_response_start timestamp,
    best_response_end timestamp,
    entry_date timestamp,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS therapy_pid_index ON kc.therapy (pid);
CREATE INDEX IF NOT EXISTS therapy_sample_index ON kc.therapy (sample);

CREATE TABLE IF NOT EXISTS kc.hla_typing(
                                              id       uuid unique not null,
                                              pid varchar(32) not null,
                                              sample varchar(64),
                                              hla_locus varchar(64),
                                              hla_sample_name varchar(64),
                                              hla_sample_value varchar(64),
                                              documentation_date                     timestamp,
                                              entry_date                     timestamp,
                                              PRIMARY KEY (id),
                                              FOREIGN KEY (pid) REFERENCES kc.patients(pid)
                                                  ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS hla_typing_pid_index ON kc.hla_typing (pid);
CREATE INDEX IF NOT EXISTS hla_typing_sample_index ON kc.hla_typing (sample);

CREATE TABLE IF NOT EXISTS kc.pharmacogenomic_result(
                                                          id uuid unique not null,
                                                          pid varchar(32) not null,
                                                          sample varchar(64) not null,

                                                          gene varchar(256) not null,
                                                          harmonized_genotype varchar(256) not null,
                                                          harmonized_phenotype varchar(256) not null,
                                                          pharmacogenomic_sample varchar(256) not null,

                                                          stargazer_genotype varchar(256),
                                                          stargazer_curated_genotype varchar(256),
                                                          stargazer_genotype_tags varchar(256),
                                                          aldy_genotype varchar(256),
                                                          aldy_curated_genotype varchar(256),
                                                          aldy_genotype_tags varchar(256),
                                                          pypgx_genotype varchar(256),
                                                          pypgx_curated_genotype varchar(256),
                                                          pypgx_genotype_tags varchar(256),
                                                          cyrius_genotype varchar(256),
                                                          cyrius_curated_genotype varchar(256),
                                                          cyrius_genotype_tags varchar(256),
                                                          stargazer_phenotype varchar(256),
                                                          pypgx_phenotype varchar(256),
                                                          stargazer_dip_sv varchar(256),
                                                          pypgx_cnv varchar(256),
                                                          harmonization_comment varchar(256),
                                                          harm_allele1 varchar(256),
                                                          harm_allele2 varchar(256),

                                                          documentation_date timestamp ,
                                                          entry_date  timestamp NOT NULL DEFAULT current_timestamp,
                                                          PRIMARY KEY (id),
                                                          FOREIGN KEY (pid) REFERENCES kc.patients(pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS pharmacogenomic_result_pid_index ON kc.pharmacogenomic_result(pid);
CREATE INDEX IF NOT EXISTS pharmacogenomic_result_sample_index ON kc.pharmacogenomic_result(sample);

CREATE TABLE IF NOT EXISTS kc.pharmacogenomic_recommendation(
                                                                  id uuid unique not null,
                                                                  pid varchar(32) not null,
                                                                  sample varchar(64) not null,

                                                                  gene varchar(256) not null,
                                                                  harmonized_genotype varchar(256) not null,
                                                                  harmonized_phenotype varchar(256) not null,
                                                                  pharmacogenomic_sample varchar(256) not null,

                                                                  drug varchar(1028) not null,
                                                                  recommendation varchar(4096),
                                                                  knowledgebase varchar(256),

                                                                  documentation_date timestamp ,
                                                                  entry_date  timestamp NOT NULL DEFAULT current_timestamp,
                                                                  PRIMARY KEY (id),
                                                                  FOREIGN KEY (pid) REFERENCES kc.patients(pid)
                                                                      ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS pharmacogenomic_recommendation_pid_index ON kc.pharmacogenomic_recommendation(pid);
CREATE INDEX IF NOT EXISTS pharmacogenomic_recommendation_sample_index ON kc.pharmacogenomic_recommendation(sample);

-- all integrated biomarker --
CREATE TABLE IF NOT EXISTS kc.integrated_biomarker
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64),
    diagnosis				varchar(256),
    hrd					integer,
    lst					integer,
    tai					integer,
    snvs				integer,
    msisensor				numeric,
    ploidy				integer,
    purity				integer,
    indels				integer,
    signatures				varchar(2048)[],
    somatic				varchar(2048)[],
    germline				varchar(2048)[],
    cellcycle				varchar(2048)[],
    ras					varchar(2048)[],
    rtk					varchar(2048)[],
    developmental			varchar(2048)[],
    other				varchar(2048)[],
    mtor				varchar(2048)[],
    dnarepair				varchar(2048)[],
    immunotherapy			varchar(2048)[],
    sequencing				varchar(256),
    tmb				numeric,
    tmbhigh				numeric,
    telomerecontent			numeric,
    altscore				numeric,
    basket_geneswithhits			varchar(256)[],
    topart_geneswithhits			varchar(256)[],
    quality varchar(256),
    documentation_date				timestamp,
    entry_date           timestamp default CURRENT_TIMESTAMP not null,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS integrated_biomarker_pid_index ON kc.integrated_biomarker (pid);
CREATE INDEX IF NOT EXISTS integrated_biomarker_sample_index ON kc.integrated_biomarker (sample);

DROP MATERIALIZED VIEW IF EXISTS kc.top_art_biomarker_no_exist;
CREATE MATERIALIZED VIEW kc.top_art_biomarker_no_exist AS (
                                                          SELECT * FROM pool.integrated_biomarker
                                                          WHERE uuid_generate_v5(UUID_NS_OID(),'ibm_top_art' || id||pid||coalesce(sample,''))
                                                                    NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                              );

DROP MATERIALIZED VIEW IF EXISTS kc.top_art_biomarker_exist;
CREATE MATERIALIZED VIEW kc.top_art_biomarker_exist AS (
                                                       SELECT * FROM pool.integrated_biomarker
                                                       WHERE uuid_generate_v5(UUID_NS_OID(),'ibm_top_art' || id||pid||coalesce(sample,''))
                                                                 IN (SELECT biomarker_id FROM kc.biomarker)
                                                           );

-- Genes with hits by Patient --
DROP MATERIALIZED VIEW IF EXISTS kc.basket_geneswithhits CASCADE;
CREATE MATERIALIZED VIEW  kc.basket_geneswithhits AS
(
SELECT DISTINCT  pid ,   sample,  s.t1     AS gene FROM kc.integrated_biomarker CROSS JOIN LATERAL unnest(basket_geneswithhits  ) s(t1)
    );
CREATE UNIQUE INDEX IF NOT EXISTS basket_geneswithhits_unique_index ON kc.basket_geneswithhits (pid,sample,gene);

DROP MATERIALIZED VIEW IF EXISTS kc.topart_geneswithhits CASCADE;
CREATE MATERIALIZED VIEW  kc.topart_geneswithhits AS
(
SELECT DISTINCT  pid ,   sample,  s.t1     AS gene FROM kc.integrated_biomarker CROSS JOIN LATERAL unnest(topart_geneswithhits  ) s(t1)
    );
CREATE UNIQUE INDEX IF NOT EXISTS topart_geneswithhits_unique_index ON kc.topart_geneswithhits (pid,sample,gene);

-- CNV Plots --
CREATE TABLE IF NOT EXISTS kc.cnv_plot
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    sample varchar(64),
    cnv_plot_file bytea,
    cnv_plot_file_name varchar(1024),
    cnv_plot_file_type varchar(64),
    date_cnv_plot_file timestamp,
    cnv_plot_file_size numeric,
    cnv_plot_baf boolean,
    documentation_date timestamp,
    entry_date timestamp default CURRENT_TIMESTAMP not null,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS cnv_plot_pid_index ON kc.cnv_plot (pid);
CREATE INDEX IF NOT EXISTS cnv_plot_sample_index ON kc.cnv_plot (sample);

-- MBM files --
CREATE TABLE IF NOT EXISTS kc.mbm_files
(
    id UUID UNIQUE not null,
    pid varchar(32) not null,
    sample varchar(128),
    file_data bytea,
    file_name varchar(1024) UNIQUE,
    file_type varchar(128),
    file_date timestamp,
    file_size numeric,
    documentation_date timestamp,
    entry_date  timestamp default CURRENT_TIMESTAMP not null,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mbm_files_pid_index ON kc.mbm_files (pid);
CREATE UNIQUE INDEX IF NOT EXISTS mbm_files_name_index ON kc.mbm_files (file_name);
CREATE INDEX IF NOT EXISTS mbm_files_sample_index ON kc.mbm_files (sample);

-- Methylation Classifier --
CREATE TABLE IF NOT EXISTS kc.methylation_classifier_cut_offs(
                                                   "type" varchar,
                                                   "version" varchar,
                                                   cut_off numeric,
                                                   entry_date timestamp
);
CREATE UNIQUE INDEX IF NOT EXISTS methylation_classifier_cut_offs_unique_index ON kc.methylation_classifier_cut_offs ("type","version");

CREATE TABLE IF NOT EXISTS kc.methylation_classifier
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    "type"                       varchar(64),
    "version"                       varchar(64),
    "prediction"	    varchar(256),
    "probability"    numeric,
    "diagnosis"    varchar(256),
    "description"    varchar(2048),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    cut_off numeric,
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS methylation_classifier_pid_index ON kc.methylation_classifier (pid);

DROP MATERIALIZED VIEW IF EXISTS kc.methylation_score CASCADE;
CREATE MATERIALIZED VIEW  kc.methylation_score AS (
                                                  SELECT sample, pid, "version", "type",entry_date, documentation_date,
                                                         uuid_generate_v5(UUID_NS_OID(),array_to_string(ids, ', ')) AS id,
                                                         replace(array_to_string(predictions, ', '),'"','') AS predictions
                                                  FROM (
                                                           SELECT sample, pid,"version","type",entry_date, documentation_date,
                                                                  array_agg(DISTINCT prediction)       FILTER (WHERE prediction IS NOT NULL)   AS predictions,
                                                                  array_agg(DISTINCT id)       FILTER (WHERE id IS NOT NULL)   AS ids
                                                           FROM kc.methylation_classifier AS methylation_classifier
                                                           WHERE pid IN (SELECT pid FROM kc.pids)
                                                             AND probability > cut_off
                                                           GROUP BY sample, "version","type", pid,entry_date, documentation_date
                                                       ) AS a
                                                      );
CREATE INDEX IF NOT EXISTS methylation_score_pid_index    ON kc.methylation_score (pid);
CREATE UNIQUE INDEX IF NOT EXISTS methylation_score_id_index ON kc.methylation_score (id);

-- Mutational Signatures --
create table IF NOT EXISTS kc.mutational_signature
(
    id uuid not null
        primary key,
    pid varchar(32) not null
        references kc.patients
            on delete cascade,
    sample varchar(64) not null,
    mutational_signature_sample varchar(64),
    normalised_upper_border numeric,
    mutational_signature varchar(16),
    relative_upper_border numeric,
    relative_lower_border numeric,
    normalised_lower_border numeric,
    normalised_exposure numeric,
    exposure numeric,
    lower_border numeric,
    upper_border numeric,
    entry_date timestamp default CURRENT_TIMESTAMP not null,
    documentation_date timestamp
);

DROP MATERIALIZED VIEW IF EXISTS kc.ibm_mut_sigs_splitted CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_mut_sigs_splitted AS
(
SELECT DISTINCT
    biomarker_id, uuid_generate_v5(UUID_NS_OID(),split_part(trim(signature), ' ', 1) || "id" ) AS  id,pid, a.sample,
    split_part(trim(signature), ' ', 1) AS sig_short, split_part(trim(signature),' CI=[',1) AS sig_full, "user", entry_date,
    documentation_date, comment,
    split_part(split_part(split_part(trim(signature),'CI=[',2),']',1),',',1)::integer AS confidence_start,
    split_part(split_part(split_part(trim(signature),'CI=[',2),']',1),',',2)::integer  AS confidence_end,
    exposure AS snvs,
    ms.samples AS samples,
    sequencing
FROM(
        SELECT DISTINCT
            id AS  biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_mut_sig' || "id" ) AS  id, pid, sample,
            unnest(signatures) AS signature, sequencing,
            'System' AS "user",  documentation_date,entry_date, 'Original data' AS comment FROM kc.integrated_biomarker ) AS a

        LEFT JOIN
    (SELECT DISTINCT
         sample,mutational_signature,   array_agg(DISTINCT mutational_signature_sample)  FILTER (WHERE mutational_signature_sample IS NOT NULL) AS samples
     FROM kc.mutational_signature AS ms
     WHERE mutational_signature != 'total'
     GROUP BY sample,mutational_signature) AS ms
    ON ms.sample = a.sample AND ms.mutational_signature = split_part(trim(signature), ' ', 1)
        LEFT JOIN
    (SELECT DISTINCT sample, exposure FROM kc.mutational_signature AS ms WHERE mutational_signature = 'total') AS t
    ON a.sample = t.sample
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_mut_sigs_splitted_unique_index    ON kc.ibm_mut_sigs_splitted (id);
CREATE INDEX IF NOT EXISTS ibm_mut_sigs_splitted_pid_index    ON kc.ibm_mut_sigs_splitted (pid);

DROP MATERIALIZED VIEW IF EXISTS kc.ibm_mut_sigs CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_mut_sigs AS
(
SELECT DISTINCT
    uuid_generate_v5(UUID_NS_OID(),'ibm_mut_sigs' || "id" ) AS     id,
    uuid_generate_v5(UUID_NS_OID(),array_to_string(  ARRAY(
                                                             select split_part(trim(t.val), ' ', 1)
                                                             FROM unnest(signatures) AS  t(val)
                                                             ORDER BY  substr(split_part(trim(t.val), ' ', 1),3,length(split_part(trim(t.val), ' ', 1)))::integer
                                                         ), ', ')|| "id" ) AS  biomarker_id,
    pid, a.sample,
    array_to_string(  ARRAY(
                              select split_part(trim(t.val), ' ', 1)
                              FROM unnest(signatures) AS  t(val)
                              ORDER BY  substr(split_part(trim(t.val), ' ', 1),3,length(split_part(trim(t.val), ' ', 1)))::integer
                          ), ', ') AS signature,
    exposure AS snvs,
    'System' AS "user", documentation_date, entry_date, 'Original data' AS comment FROM kc.integrated_biomarker AS a
                                                                          LEFT JOIN
                                                                      (SELECT DISTINCT sample, exposure FROM kc.mutational_signature AS ms WHERE mutational_signature = 'total') AS t
                                                                      ON a.sample = t.sample
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_mut_sigs_unique_index    ON kc.ibm_mut_sigs (id);
CREATE INDEX IF NOT EXISTS ibm_mut_sigs_pid_index    ON kc.ibm_mut_sigs (pid);

CREATE TABLE IF NOT EXISTS kc."mut_sig_plots"
(
    sample               varchar  not null primary key,
    pid     varchar             not null,
    mut_sig_file_size   numeric              not null,
    mut_sig_file_type   varchar             not null,
    mut_sig_file_name   varchar             not null,
    mut_sig_file   bytea               not null,
    timestamp  timestamp default CURRENT_TIMESTAMP not null
);
CREATE INDEX IF NOT EXISTS mut_sig_plots_pid_index    ON kc.mut_sig_plots (pid);

DROP VIEW IF EXISTS kc.patients_without_mutsig_plot;
CREATE VIEW kc.patients_without_mutsig_plot AS (
                                               SELECT pid FROM kc.patients AS patient WHERE pid NOT IN (SELECT pid FROM kc.mut_sig_plots)
                                                   );

-- Entity --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_entity CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_entity AS
( SELECT DISTINCT
      id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_entity' || "id" ) AS  id, pid, sample, diagnosis as entity, 'System' AS "user",
     entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_entity_unique_index ON kc.ibm_entity (id);
CREATE INDEX IF NOT EXISTS ibm_entity_pid_index ON kc.ibm_entity (pid);
CREATE INDEX IF NOT EXISTS ibm_entity_sample_index ON kc.ibm_entity (sample);

DROP VIEW IF EXISTS kc.ibm_entities CASCADE;
CREATE VIEW  kc.ibm_entities AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, entity,  "user", date, comment
FROM kc.ibm_entity
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, entity,  "user", date, comment
FROM kc.ibm_entity_history
    );

-- Quality --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_rna_quality CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_rna_quality AS
(
SELECT DISTINCT
    id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_rna_quality' || "id" ) AS  id, pid, sample,
    CASE WHEN (quality IS NOT NULL) THEN replace(quality, 'good quality', 'NA') else 'NA' END AS quality,
    string_to_array(quality,','),
    CASE WHEN(split_part(split_part(quality, '% RNA duplication rate',1),'% RNA mapping rate, ',2) IS NOT NULL AND
              split_part(split_part(quality, '% RNA duplication rate',1),'% RNA mapping rate, ',2) != '') THEN
             split_part(split_part(quality, '% RNA duplication rate',1),'% RNA mapping rate, ',2)::integer END as rna_dup_rate,
    CASE WHEN(split_part(split_part(quality, 'M RNA library size',1),'% RNA duplication rate, ',2) IS NOT NULL AND
              split_part(split_part(quality, 'M RNA library size',1),'% RNA duplication rate, ',2) != '') THEN
             split_part(split_part(quality, 'M RNA library size',1),'% RNA duplication rate, ',2)::integer END as library_size,
    'Original data' AS comment,
    'System' AS "user",
    entry_date AS date
FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_rna_quality_unique_index ON kc.ibm_rna_quality (id);
CREATE INDEX IF NOT EXISTS ibm_rna_quality_pid_index ON kc.ibm_rna_quality (pid);
CREATE INDEX IF NOT EXISTS ibm_rna_quality_sample_index ON kc.ibm_rna_quality (sample);

DROP VIEW IF EXISTS kc.ibm_rna_qualities CASCADE;
CREATE VIEW  kc.ibm_rna_qualities AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, quality,  "user", "date","comment",
    CASE WHEN(rna_dup_rate > 80 OR library_size < 30) THEN false ELSE null::boolean END AS warning,
    CASE WHEN(rna_dup_rate > 80 AND library_size < 30) THEN '>80% RNA duplication rate and <30M RNA library size'
         WHEN(rna_dup_rate > 80) THEN '>80% RNA duplication rate'
         WHEN(library_size < 30) THEN '<30M RNA library size'
         ELSE 'No Warning' END AS warning_text,
    '' AS warning_comment
FROM kc.ibm_rna_quality
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, quality,  "user", "date",
    "comment", warning, warning_text, warning_comment
FROM kc.ibm_rna_quality_history
    );

--	Mutational Load of the Tumor --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_mutational_load CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_mutational_load AS
(
SELECT DISTINCT
    id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_mutational_load' || "id" ) AS  id, pid, sample,
    snvs AS count_snvs, indels AS count_indels, tmb, tmbhigh,
    CASE WHEN (snvs IS NOT NULL) THEN true ELSE false END AS count_snvs_available,
    CASE WHEN (indels IS NOT NULL) THEN true ELSE false END AS count_indels_available,
    CASE WHEN (tmb IS NOT NULL) THEN true ELSE false END AS tmb_available,
    CASE WHEN (tmbhigh IS NOT NULL) THEN true ELSE false END AS tmbhigh_available,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_mutational_load_unique_index ON kc.ibm_mutational_load (id);
CREATE INDEX IF NOT EXISTS ibm_mutational_load_pid_index ON kc.ibm_mutational_load (pid);
CREATE INDEX IF NOT EXISTS ibm_mutational_load_sample_index ON kc.ibm_mutational_load (sample);

DROP VIEW IF EXISTS kc.ibm_mutational_loads CASCADE;
CREATE VIEW  kc.ibm_mutational_loads AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, count_snvs,count_indels, tmb, tmbhigh,  count_snvs_available,
    count_indels_available,
    tmb_available,
    tmbhigh_available, "user", date, comment
FROM kc.ibm_mutational_load
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, count_snvs,count_indels,tmb, tmbhigh,  count_snvs_available,
    count_indels_available,
    tmb_available,
    tmbhigh_available,  "user", date, comment
FROM kc.ibm_mutational_load_history
    );

-- HRD / LST / TAI --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_hrd_lst_tai CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_hrd_lst_tai AS
(
SELECT DISTINCT
    id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_hrd_lst_tai' || "id" ) AS  id, pid, sample,  hrd,
    lst, tai,
    CASE WHEN (hrd IS NOT NULL) THEN true ELSE false END AS hrd_available,
    CASE WHEN (lst IS NOT NULL) THEN true ELSE false END AS lst_available,
    CASE WHEN (tai IS NOT NULL) THEN true ELSE false END AS tai_available,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_hrd_lst_tai_unique_index ON kc.ibm_hrd_lst_tai (id);
CREATE INDEX IF NOT EXISTS ibm_hrd_lst_tai_pid_index ON kc.ibm_hrd_lst_tai (pid);
CREATE INDEX IF NOT EXISTS ibm_hrd_lst_tai_sample_index ON kc.ibm_hrd_lst_tai (sample);

DROP VIEW IF EXISTS kc.ibm_hrd_lst_tais CASCADE;
CREATE VIEW  kc.ibm_hrd_lst_tais AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, hrd, lst, tai,
    hrd_available ,
    lst_available ,
    tai_available ,  "user", date, comment,
    null::boolean AS hrd_warning, 'No Warning' AS hrd_warning_text, '' AS hrd_warning_comment,
    null::boolean AS lst_warning, 'No Warning' AS lst_warning_text, '' AS lst_warning_comment,
    null::boolean AS tai_warning, 'No Warning' AS tai_warning_text, '' AS tai_warning_comment
FROM kc.ibm_hrd_lst_tai
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, hrd, lst, tai,
    hrd_available ,
    lst_available ,
    tai_available ,  "user", date, comment,
    hrd_warning, hrd_warning_text, hrd_warning_comment,
    lst_warning, lst_warning_text, lst_warning_comment,
    tai_warning, tai_warning_text, tai_warning_comment
FROM kc.ibm_hrd_lst_tai_history
    );

--	MSI --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_msi CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_msi AS
(
SELECT DISTINCT
    id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_msi' || "id" ) AS  id, pid, sample,
    msisensor AS msi , CASE WHEN (msisensor IS NOT NULL)THEN true ELSE false END AS msi_available,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_msi_unique_index ON kc.ibm_msi (id);
CREATE INDEX IF NOT EXISTS ibm_msi_pid_index ON kc.ibm_msi (pid);
CREATE INDEX IF NOT EXISTS ibm_msi_sample_index ON kc.ibm_msi (sample);

DROP VIEW IF EXISTS kc.ibm_msis CASCADE;
CREATE VIEW  kc.ibm_msis AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, msi,msi_available,  "user", date, comment, null::boolean AS warning, 'No Warning' AS warning_text, '' AS warning_comment
FROM kc.ibm_msi
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, msi,msi_available,  "user", date, comment, warning, warning_text, warning_comment
FROM kc.ibm_msi_history
    );

-- Purity --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_purity CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_purity AS
( SELECT DISTINCT
      id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_purity' || "id" ) AS  id,
      pid, sample, purity, 'System' AS "user", entry_date AS date, 'Original data' AS comment,
      CASE WHEN (   purity is null) THEN false ELSE true END AS     available FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_purity_unique_index ON kc.ibm_purity (id);
CREATE INDEX IF NOT EXISTS ibm_purity_pid_index ON kc.ibm_purity (pid);
CREATE INDEX IF NOT EXISTS ibm_purity_sample_index ON kc.ibm_purity (sample);

DROP  VIEW IF EXISTS kc.ibm_purities CASCADE;
CREATE  VIEW  kc.ibm_purities AS
(
SELECT DISTINCT id,
                biomarker_id,
                pid,
                sample,
                purity,
                available,
                "user",
                date,
                comment, null::boolean AS warning, 'No Warning' AS warning_text, '' AS warning_comment
FROM kc.ibm_purity
UNION
SELECT DISTINCT id,
                biomarker_id,
                pid,
                sample,
                purity,
                available,
                "user",
                date,
                comment,warning, warning_text, warning_comment
FROM kc.ibm_purity_history
    );

-- Ploidy --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_ploidy CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_ploidy AS
( SELECT DISTINCT
      id AS  biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_ploidy' || "id" ) AS  id, pid,
      sample,  ploidy, 'System' AS "user", entry_date AS date, 'Original data' AS comment,
      CASE WHEN (  purity is null) THEN false ELSE true END AS     available FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_ploidy_unique_index ON kc.ibm_ploidy (id);
CREATE INDEX IF NOT EXISTS ibm_ploidy_pid_index ON kc.ibm_ploidy (pid);
CREATE INDEX IF NOT EXISTS ibm_ploidy_sample_index ON kc.ibm_ploidy (sample);

DROP VIEW IF EXISTS kc.ibm_ploidies;
CREATE VIEW  kc.ibm_ploidies AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, ploidy,
    available ,  "user", date, comment, null::boolean AS warning, 'No Warning' AS warning_text, '' AS warning_comment
FROM kc.ibm_ploidy
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, ploidy,
    available ,  "user", date, comment, warning,  warning_text,  warning_comment
FROM kc.ibm_ploidy_history
    );

-- Baskets --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_basket CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_basket AS
(
SELECT DISTINCT
    id AS biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_basket' || "id" ) AS  id, pid, sample,
    mtor,  dnarepair, rtk, ras, developmental, immunotherapy, cellcycle, other,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_basket_unique_index ON kc.ibm_basket (id);
CREATE INDEX IF NOT EXISTS ibm_basket_pid_index ON kc.ibm_basket (pid);
CREATE INDEX IF NOT EXISTS ibm_basket_sample_index ON kc.ibm_basket (sample);

DROP VIEW IF EXISTS kc.ibm_baskets CASCADE;
CREATE VIEW  kc.ibm_baskets AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample,  mtor ,
    dnarepair ,
    rtk ,
    ras ,
    developmental ,
    immunotherapy ,
    cellcycle ,
    other ,  "user", date, comment
FROM kc.ibm_basket
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample, mtor ,
    dnarepair ,
    rtk ,
    ras ,
    developmental ,
    immunotherapy ,
    cellcycle ,
    other ,  "user", date, comment
FROM kc.ibm_basket_history
    );

-- Mutational Signature TopArt Score --
create or replace function get_signature_score_with_snvs(signatures varchar[],  snvs_gt_25 boolean)
    returns integer
    language plpgsql
as
$$
declare
    score integer;
begin
    score = 0;
    IF (array_length(ARRAY(SELECT t.val FROM unnest(signatures)AS  t(val) WHERE
--                                                                               snvs_gt_25 = true AND
                                                                              split_part(trim(t.val), ' ', 1) like 'AC3') ,1) >0) THEN
        score = score +1;
    end if;

    IF (array_length(ARRAY(SELECT t.val
                           FROM unnest(signatures)AS  t(val) WHERE
--                                                                  snvs_gt_25 = true AND
                                                                 split_part(trim(t.val), ' ', 1) like 'AC3' AND
                                   split_part(split_part(split_part(trim(t.val), 'CI=[',2),']',1),',',1) ~ '^\d+$' AND
                                   split_part(split_part(split_part(trim(t.val), 'CI=[',2),']',1),',',1)::integer >0 AND
                                   split_part(split_part(split_part(trim(t.val), 'CI=[',2),']',1),',',2) ~ '^\d+$' AND
                                   split_part(split_part(split_part(trim(t.val), 'CI=[',2),']',1),',',2) ::integer > 0),1 ) >0) THEN
        score = score +1;
    end if;

    return score;
end;
$$;

-- TopArt --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_top_art CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_top_art AS
(
SELECT DISTINCT
    id AS  biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_top_art' || "id" ) AS  id, pid, sample,
    signatures, snvs,
    get_signature_score_with_snvs(signatures, CASE WHEN snvs > 25 THEN true ELSE false END) AS signatures_score, true AS signatures_score_available,
    somatic, null AS somatic_score, true AS somatic_score_available,
    germline, null AS germline_score,  true AS germline_score_available,
    hrd,tai, lst,
    CASE WHEN (            hrd        IS NOT NULL) THEN true ELSE false END  hrd_available ,
    CASE WHEN (           lst       IS NOT NULL) THEN true ELSE false END  lst_available ,
    CASE WHEN (            tai        IS NOT NULL) THEN true ELSE false END  tai_available ,
    CASE WHEN((hrd + lst) > 20)  THEN 2 WHEN((hrd + lst) > 10) THEN 1 ELSE    0 END AS hrd_lst_score,true AS hrd_lst_score_available,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_top_art_unique_index ON kc.ibm_top_art (id);
CREATE INDEX IF NOT EXISTS ibm_top_art_pid_index ON kc.ibm_top_art (pid);
CREATE INDEX IF NOT EXISTS ibm_top_art_sample_index ON kc.ibm_top_art (sample);

DROP VIEW IF EXISTS kc.ibm_top_arts CASCADE;
CREATE VIEW  kc.ibm_top_arts AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample, signatures ,signatures_score,
    somatic ,somatic_score,
    germline , germline_score,hrd, tai, lst,
    hrd_available ,
    lst_available ,
    tai_available ,
    hrd_lst_score,
    signatures_score_available, somatic_score_available, germline_score_available, hrd_lst_score_available,
    "user", date, comment
FROM kc.ibm_top_art_history
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample,  signatures ,signatures_score::integer,
    somatic ,somatic_score::integer,
    germline , germline_score::integer, hrd, tai, lst,
    hrd_available ,
    lst_available ,
    tai_available ,
    hrd_lst_score::integer   ,
    signatures_score_available, somatic_score_available, germline_score_available, hrd_lst_score_available,
    "user", date, comment
FROM kc.ibm_top_art
    );

-- Altscore --
DROP MATERIALIZED VIEW IF EXISTS kc.ibm_altscore CASCADE;
CREATE MATERIALIZED VIEW  kc.ibm_altscore AS
(
SELECT DISTINCT
    id AS  biomarker_id,  uuid_generate_v5(UUID_NS_OID(),'ibm_altscore' || "id" ) AS  id, pid, sample,
    altscore, telomerecontent, CASE WHEN( altscore IS NOT NULL) THEN true ELSE false END AS altscore_available, CASE WHEN( telomerecontent IS NOT NULL) THEN true ELSE false END AS telomerecontent_available,
    'System' AS "user", entry_date AS date, 'Original data' AS comment FROM kc.integrated_biomarker
    );
CREATE UNIQUE INDEX IF NOT EXISTS ibm_altscore_unique_index ON kc.ibm_altscore (id);
CREATE INDEX IF NOT EXISTS ibm_altscore_pid_index ON kc.ibm_altscore (pid);
CREATE INDEX IF NOT EXISTS ibm_altscore_sample_index ON kc.ibm_altscore (sample);

DROP VIEW IF EXISTS kc.ibm_altscores CASCADE;
CREATE VIEW  kc.ibm_altscores AS
(
SELECT DISTINCT
    id, biomarker_id, pid, sample,    altscore, telomerecontent  ,altscore_available, telomerecontent_available, "user", date, comment
FROM kc.ibm_altscore
UNION
SELECT DISTINCT
    id, biomarker_id, pid, sample,   altscore, telomerecontent,altscore_available, telomerecontent_available,  "user", date, comment
FROM kc.ibm_altscore_history
    );

-- Pathways --
DROP VIEW IF EXISTS kc.pathway_descriptions CASCADE;
CREATE VIEW kc.pathway_descriptions AS
(
SELECT DISTINCT
    pd.id AS id,
    origin_id,
    parent_id,
    origin_id_readable,
    pathway AS pathway,
    gene AS gene,
    description AS description,
    knowledgebase AS knowledge_base,
    "user",
    url AS url,
    state AS state,
    comment AS comment,
    timestamp AS timestamp, source, creator, creation_date, review_date, revision_flag
FROM kc_wdb.pathway_description_newest AS pd
WHERE state != 'Outdated' AND state != 'Rejected'
    );

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_pathway_descriptions CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_pathway_descriptions AS
(
SELECT DISTINCT
    pathway,
    gene,
    knowledge_base
FROM kc.pathway_descriptions AS pd
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_pathway_descriptions_unique_index ON kc.distinct_pathway_descriptions (pathway,gene);
CREATE INDEX IF NOT EXISTS distinct_pathway_descriptions_index ON kc.distinct_pathway_descriptions (gene);

-- Biomarker descriptions --
DROP  VIEW IF EXISTS kc.biomarker_descriptions CASCADE;
CREATE  VIEW kc.biomarker_descriptions AS
(
SELECT DISTINCT
    id AS id,
    origin_id,
    parent_id,
    origin_id_readable,
    description AS description,
    knowledgebase AS knowledgebase,
    biomarker AS biomarker,
    biomarker_type AS biomarker_type, tags,
    "user",
    type,
    evidence_level, evidence_level_source, level_of_evidence_text, level_of_evidence_score,
    comment,
    state,
    timestamp AS timestamp, source, creator, creation_date, review_date, revision_flag
FROM kc_wdb.biomarker_description_newest WHERE state != 'Outdated' AND state != 'Rejected'
    );

-- Biomarker Descriptions
DROP MATERIALIZED VIEW IF EXISTS kc.distinct_biomarker_descriptions CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_biomarker_descriptions AS
(
SELECT DISTINCT
    biomarker, description, type, tags,
    knowledgebase AS  knowledge_base
FROM kc.biomarker_descriptions AS d1
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_biomarker_descriptions_unique_index ON kc.distinct_biomarker_descriptions (biomarker,tags, type, description, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_biomarker_descriptions_biomarker_index ON kc.distinct_biomarker_descriptions (biomarker);

-- Effects --
DROP  VIEW IF EXISTS kc.effects CASCADE;
CREATE  VIEW kc.effects AS
(
SELECT DISTINCT
    parent_id,
    origin_id,
    origin_id_readable,
    biomarker ,
    fusion ,
    tags,
    effect,
    type AS "effect_type",
    biomarker_type,
    target_pos_neg, alteration_pos_neg,
    "user",evidence_level, evidence_level_source, level_of_evidence_text, level_of_evidence_score,
    knowledgebase AS knowledge_base,
    state AS "state",
    id AS id,
    alteration AS alteration,
    comment AS comment,
    timestamp AS timestamp, source, creator, creation_date, review_date, revision_flag
FROM kc_wdb.effect_information_newest AS ei1 WHERE state != 'Outdated' AND state != 'Rejected'
    );

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations AS
(
SELECT DISTINCT
    id, biomarker, fusion, alteration,
    tags, effect_type || ': ' || effect as effect,evidence_level,level_of_evidence_score, evidence_level_source, level_of_evidence_text,
    knowledge_base
FROM kc.effects AS e1
UNION
SELECT DISTINCT
    id,  fusion AS biomarker, biomarker AS fusion, alteration,
    tags,effect_type || ': ' || effect as effect,evidence_level,level_of_evidence_score, evidence_level_source, level_of_evidence_text,
    knowledge_base
FROM kc.effects AS e2
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_unique_index ON kc.distinct_effect_informations (id, biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_alteration_index ON kc.distinct_effect_informations (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_biomarker_index ON kc.distinct_effect_informations (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations_variants CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations_variants AS
(
SELECT DISTINCT * FROM kc.distinct_effect_informations WHERE alteration IS NOT NULL AND ('SNV' = ANY(tags::text[]) OR 'Indel' = ANY(tags::text[]) OR 'MNV' = ANY(tags::text[]) OR 'gSmVs' = ANY(tags::text[]) OR 'SNV Germline' = ANY(tags::text[]) OR 'Indel Germline' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_variants_unique_index ON kc.distinct_effect_informations_variants (id,biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_variants_index ON kc.distinct_effect_informations_variants (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_variants_biomarker_index ON kc.distinct_effect_informations_variants (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations_fusions CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations_fusions AS
(
SELECT DISTINCT * FROM kc.distinct_effect_informations WHERE alteration IS NOT NULL AND  ('Fusion' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_fusions_unique_index ON kc.distinct_effect_informations_fusions (id, biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_fusions_index ON kc.distinct_effect_informations_fusions (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_fusions_biomarker_index ON kc.distinct_effect_informations_fusions (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations_svs CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations_svs AS
(
SELECT DISTINCT * FROM kc.distinct_effect_informations WHERE alteration IS NOT NULL AND  ('SV' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_svs_unique_index ON kc.distinct_effect_informations_svs (id,biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_svs_index ON kc.distinct_effect_informations_svs (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_svs_biomarker_index ON kc.distinct_effect_informations_svs (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations_cnvs CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations_cnvs AS
(
SELECT DISTINCT * FROM kc.distinct_effect_informations WHERE alteration IS NOT NULL AND  ('CNV' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_cnvs_unique_index ON kc.distinct_effect_informations_cnvs (id,biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_cnvs_index ON kc.distinct_effect_informations_cnvs (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_cnvs_biomarker_index ON kc.distinct_effect_informations_cnvs (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_effect_informations_rna CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_effect_informations_rna AS
(
SELECT DISTINCT * FROM kc.distinct_effect_informations WHERE alteration IS NOT NULL AND  ('RNA' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_effect_informations_rna_unique_index ON kc.distinct_effect_informations_rna (id,biomarker);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_rna_index ON kc.distinct_effect_informations_rna (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_effect_informations_rna_biomarker_index ON kc.distinct_effect_informations_rna (biomarker);

-- Drugs --
DROP  VIEW IF EXISTS kc.drugs CASCADE;
CREATE  VIEW kc.drugs AS
(
SELECT
    id,
    origin_id,
    parent_id,
    origin_id_readable,
    biomarker ,
    fusion ,
    tags,
    alteration,
    entity,
    biomarker_type,
    target_pos_neg, alteration_pos_neg, entity_pos_neg,
    drug, drug_expression, effect_of_drug,
    evidence_level, evidence_level_source, level_of_evidence_text, level_of_evidence_score,
    prescription_information, evidence_text,  state,
    knowledgebase AS knowledge_base, "user" AS "user", source,
    comment, timestamp, creator, creation_date, review_date, revision_flag
FROM kc_wdb.drug_information_newest AS ei1 WHERE state != 'Outdated' AND state != 'Rejected'
    );

-- Drug informations --
DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations AS
(
SELECT DISTINCT
    biomarker, fusion, alteration,
    tags, drug, evidence_level,level_of_evidence_score, evidence_level_source, level_of_evidence_text,
    knowledge_base
FROM kc.drugs AS d1
UNION
SELECT DISTINCT
    fusion AS biomarker, biomarker AS fusion, alteration,
    tags, drug,evidence_level,level_of_evidence_score,evidence_level_source, level_of_evidence_text,
    knowledge_base
FROM kc.drugs AS d2
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_unique_index ON kc.distinct_drug_informations (biomarker,fusion,tags, alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_index ON kc.distinct_drug_informations (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_biomarker_index ON kc.distinct_drug_informations (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations_variants CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations_variants AS
(
SELECT * FROM kc.distinct_drug_informations WHERE alteration IS NOT NULL AND ('SNV' = ANY(tags::text[]) OR 'Indel' = ANY(tags::text[]) OR 'MNV' = ANY(tags::text[]) OR 'gSmVs' = ANY(tags::text[]) OR 'SNV Germline' = ANY(tags::text[]) OR 'Indel Germline' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_variants_unique_index ON kc.distinct_drug_informations_variants (biomarker,fusion,tags, alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_variants_index ON kc.distinct_drug_informations_variants (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_variants_biomarker_index ON kc.distinct_drug_informations_variants (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations_fusions CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations_fusions AS
(
SELECT * FROM kc.distinct_drug_informations WHERE alteration IS NOT NULL AND ('Fusion' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_fusions_unique_index ON kc.distinct_drug_informations_fusions (biomarker,fusion, tags,alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_fusions_index ON kc.distinct_drug_informations_fusions (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_fusions_biomarker_index ON kc.distinct_drug_informations_fusions (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations_svs CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations_svs AS
(
SELECT * FROM kc.distinct_drug_informations WHERE alteration IS NOT NULL AND ('SV' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_svs_unique_index ON kc.distinct_drug_informations_svs (biomarker,fusion,tags, alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_svs_index ON kc.distinct_drug_informations_svs (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_svs_biomarker_index ON kc.distinct_drug_informations_svs (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations_rna CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations_rna AS
(
SELECT * FROM kc.distinct_drug_informations WHERE alteration IS NOT NULL AND ('RNA' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_rna_unique_index ON kc.distinct_drug_informations_rna (biomarker,fusion, tags, alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_rna_index ON kc.distinct_drug_informations_rna (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_rna_biomarker_index ON kc.distinct_drug_informations_rna (biomarker);

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_drug_informations_cnvs CASCADE;
CREATE MATERIALIZED VIEW IF NOT EXISTS kc.distinct_drug_informations_cnvs AS
(
SELECT * FROM kc.distinct_drug_informations WHERE alteration IS NOT NULL AND ('CNV' = ANY(tags::text[]))
    );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_drug_informations_cnvs_unique_index ON kc.distinct_drug_informations_cnvs (biomarker,fusion,tags, alteration, drug, evidence_level, knowledge_base);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_cnvs_index ON kc.distinct_drug_informations_cnvs (biomarker, alteration);
CREATE INDEX IF NOT EXISTS distinct_drug_informations_cnvs_biomarker_index ON kc.distinct_drug_informations_cnvs (biomarker);

create foreign table IF NOT EXISTS kc_wdb.drug_information_without_lfd_nr
    (
        id uuid options (column_name 'id') not null,
        origin_id uuid options (column_name 'origin_id'),
        parent_id uuid options (column_name 'parent_id'),
        biomarker varchar options (column_name 'biomarker') not null,
        fusion varchar options (column_name 'fusion'),
        biomarker_type varchar options (column_name 'biomarker_type') not null,
        tags varchar[] options (column_name 'tags') not null,
        alteration varchar options (column_name 'alteration'),
        entity varchar options (column_name 'entity'),
        target_pos_neg boolean options (column_name 'target_pos_neg'),
        alteration_pos_neg boolean options (column_name 'alteration_pos_neg'),
        entity_pos_neg boolean options (column_name 'entity_pos_neg'),
        drug varchar options (column_name 'drug'),
        drug_expression json options (column_name 'drug_expression'),
        effect_of_drug varchar options (column_name 'effect_of_drug'),
        evidence_level varchar options (column_name 'evidence_level'),
        evidence_level_source varchar options (column_name 'evidence_level_source'),
        prescription_information varchar options (column_name 'prescription_information'),
        evidence_text varchar options (column_name 'evidence_text'),
        state varchar options (column_name 'state') not null,
        knowledgebase varchar options (column_name 'knowledgebase') not null,
        "user" varchar options (column_name 'user') not null,
        source varchar options (column_name 'source'),
        comment varchar options (column_name 'comment'),
        creator varchar options (column_name 'creator'),
        revision_flag  boolean options (column_name 'revision_flag'),
        review_date   timestamp options (column_name 'review_date'),
        creation_date   timestamp options (column_name 'creation_date'),
        timestamp timestamp options (column_name 'timestamp') not null
        )
    server bockbase
    options (schema_name 'recommendations', table_name 'drug_information');

create foreign table IF NOT EXISTS kc_wdb.effect_information_without_lfd_nr
    (
        id uuid options (column_name 'id') not null,
        parent_id uuid options (column_name 'parent_id'),
        origin_id uuid options (column_name 'origin_id'),
        biomarker varchar options (column_name 'biomarker') not null,
        fusion varchar options (column_name 'fusion'),
        biomarker_type varchar options (column_name 'biomarker_type') not null,
        tags varchar[] options (column_name 'tags') not null,
        alteration varchar options (column_name 'alteration'),
        target_pos_neg boolean options (column_name 'target_pos_neg'),
        alteration_pos_neg boolean options (column_name 'alteration_pos_neg'),
        evidence_level varchar options (column_name 'evidence_level'),
        evidence_level_source varchar options (column_name 'evidence_level_source'),
        effect varchar options (column_name 'effect') not null,
        type varchar options (column_name 'type') not null,
        state varchar options (column_name 'state') not null,
        "user" varchar options (column_name 'user') not null,
        source varchar options (column_name 'source'),
        knowledgebase varchar options (column_name 'knowledgebase') not null,
        comment varchar options (column_name 'comment'),
        creator varchar options (column_name 'creator'),
        revision_flag  boolean options (column_name 'revision_flag'),
        review_date   timestamp options (column_name 'review_date'),
        creation_date   timestamp options (column_name 'creation_date'),
        timestamp timestamp options (column_name 'timestamp') not null
        )
    server bockbase
    options (schema_name 'recommendations', table_name 'effect_information');

create foreign table IF NOT EXISTS  kc_wdb.pathway_description_without_lfd_nr
    (
        id uuid options (column_name 'id') not null,
        origin_id uuid options (column_name 'origin_id'),
        parent_id uuid options (column_name 'parent_id'),
        description varchar options (column_name 'description') not null,
        pathway varchar options (column_name 'pathway') not null,
        url varchar options (column_name 'url'),
        comment varchar options (column_name 'comment'),
        gene varchar options (column_name 'gene') not null,
        knowledgebase varchar options (column_name 'knowledgebase'),
        state varchar options (column_name 'state') not null,
        "user" varchar options (column_name 'user') not null,
        source varchar options (column_name 'source'),
        creator varchar options (column_name 'creator'),
        revision_flag  boolean options (column_name 'revision_flag'),
        review_date   timestamp options (column_name 'review_date'),
        creation_date   timestamp options (column_name 'creation_date'),
        timestamp timestamp options (column_name 'timestamp') not null
        )
    server bockbase
    options (schema_name 'recommendations', table_name 'pathway_description');

create foreign table IF NOT EXISTS  kc_wdb.biomarker_description_without_lfd_nr
    (
        id uuid options (column_name 'id') not null,
        origin_id uuid options (column_name 'origin_id'),
        parent_id uuid options (column_name 'parent_id'),
        description varchar options (column_name 'description') not null,
        knowledgebase varchar options (column_name 'knowledgebase'),
        biomarker varchar options (column_name 'biomarker') not null,
        state varchar options (column_name 'state') not null,
        evidence_level varchar options (column_name 'evidence_level'),
        evidence_level_source varchar options (column_name 'evidence_level_source'),
        "user" varchar options (column_name 'user') not null,
        source varchar options (column_name 'source'),
        comment varchar options (column_name 'comment'),
        type varchar options (column_name 'type') not null,
        biomarker_type varchar options (column_name 'biomarker_type') not null,
        tags varchar[] options (column_name 'tags') not null,
        creator varchar options (column_name 'creator'),
        revision_flag  boolean options (column_name 'revision_flag'),
        review_date   timestamp options (column_name 'review_date'),
        creation_date   timestamp options (column_name 'creation_date'),
        timestamp timestamp options (column_name 'timestamp') not null
        )
    server bockbase
    options (schema_name 'recommendations', table_name 'biomarker_description');

-- Function to determinate canonical transcript --
create or replace function transform_transcripts(transcripts varchar[], main_gene varchar)
    returns jsonb[]
    language plpgsql
as
$$
declare
    result jsonb[];
begin
    -- If there are no transcripts, return null --
    IF array_length(transcripts,1) = 0 THEN
        return null;
    END IF;
    SELECT array_agg(DISTINCT attributes)    FILTER (WHERE attributes IS NOT NULL)
    INTO result
    FROM (
             SELECT
                 jsonb_strip_nulls (jsonb_object(ARRAY['rank','gene','transcript','transcript_version','exon','variant_on_gene','variant_on_protein', 'tsl', 'bp_length', 'unique','biotype'],
                                                 ARRAY[ ROW_NUMBER() OVER (ORDER BY (CASE WHEN biotype = 'protein_coding' THEN 0 ELSE 1 END),(CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST):: varchar,
                                                     split_part(a,':',1),
                                                     split_part(split_part(a,':',2),'.',1),
                                                     split_part(split_part(a,'.',2),':',1),
                                                     split_part(split_part(a,'exon',2),':',1),
                                                     split_part(split_part(a,'c.',2),':',1),
                                                     split_part(split_part(a,'p.',2),':',1),
                                                     CASE WHEN(t.tsl IS NOT NULL) THEN t.tsl::varchar END,
                                                     CASE WHEN(t.bp_length IS NOT NULL) THEN t.bp_length::varchar END,
                                                     (CASE WHEN biotype is null OR biotype = 'protein_coding' THEN
                                                               (CASE WHEN (t.tsl IS NOT NULL OR t.bp_length IS NOT NULL) THEN (NOT ( ((CASE WHEN (t.tsl IS NOT NULL) THEN t.tsl ELSE 0 END - (CASE WHEN lead(tsl, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) IS NOT NULL THEN lead(tsl, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) ELSE 0 END)) +
                                                                                                                                      (CASE WHEN (t.bp_length IS NOT NULL) THEN t.bp_length ELSE 0 END - (CASE WHEN lead(bp_length, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) IS NOT NULL THEN lead( bp_length, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) ELSE 0 END))) = 0
                                                                   OR ((CASE WHEN (t.tsl IS NOT NULL) THEN t.tsl ELSE 0 END - (CASE WHEN lag(tsl, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) IS NOT NULL THEN lag(tsl, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) ELSE 0 END)) +
                                                                       (CASE WHEN (t.bp_length IS NOT NULL) THEN t.bp_length ELSE 0 END - (CASE WHEN lag(bp_length, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST) IS NOT NULL THEN lag( bp_length, 1) OVER (ORDER BY (CASE WHEN tsl >= 0 THEN tsl END), bp_length DESC NULLS LAST)
                                                                                                                                                ELSE 0 END))) = 0)) END)
                                                           ELSE 'false' END )::varchar,
                                                     biotype
                                                     ])) AS attributes

             FROM
                 unnest(transcripts ) AS a
                     LEFT JOIN (SELECT * FROM kc_wdb.transcripts AS t_small WHERE t_small.gene = main_gene ) AS t ON split_part(split_part(a,':',2),'.',1) = t.transcript
         ) AS r;
    RETURN result;
END;
$$;

create  or replace function get_effects(gene_ varchar, tag varchar, variant_on_protein varchar, variant_on_gene varchar,
                                        exonic_classification varchar, exon varchar, fusion_gene text[], cnv_type varchar, tcn_ploidy_ratio numeric,
                                        rpkm numeric, foldchange numeric, zscore numeric)
    returns varchar[]
    language plpgsql
as
$$
declare
begin
    IF(gene_ IS NULL)THEN return null; END IF;
    IF(tag IS NULL)THEN return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations WHERE biomarker = gene_ ORDER BY effect); END IF;
    IF(tag = 'SNV' OR tag = 'Indel' OR tag = 'MNV') THEN
        IF (variant_on_protein IS NOT NULL OR variant_on_gene IS NOT NULL) THEN
            return ARRAY( SELECT DISTINCT effect FROM kc.distinct_effect_informations_variants WHERE
                    biomarker = gene_ AND (
                            alteration ilike '%' || substring(variant_on_protein from get_variant_pattern()) ||'%'
                        OR alteration ilike  SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#')
                        OR alteration ilike  SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '?'
                        OR alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '*'
                        OR alteration ilike  '%' || substring(variant_on_gene from get_variant_pattern()) ||'%'
                        OR alteration  ilike variant_on_gene
                        OR alteration ilike variant_on_protein
                        OR (exonic_classification = 'stopgain' AND alteration ilike 'Truncating Mutations')
                        OR (exon IS NOT NULL AND alteration ilike '%'|| exon || '%')
                        OR alteration ilike 'act mut'
                        OR alteration ilike 'inact mut'
                        OR alteration ilike '%mutation%'
                        OR alteration ilike 'Non-mutated'
                    )
                          ORDER BY effect
                );
        ELSE return null;
        END IF;
    END IF;
    IF(tag = 'SNV Germline' OR tag = 'Indel Germline' OR tag = 'gSmVs') THEN
        IF (variant_on_protein IS NOT NULL OR variant_on_gene IS NOT NULL) THEN
            return ARRAY( SELECT DISTINCT effect FROM kc.distinct_effect_informations_variants WHERE
                    biomarker = gene_ AND (
                            alteration ilike '%' || substring(variant_on_protein from get_variant_pattern()) ||'%'
                        OR alteration ilike  SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#')
                        OR alteration ilike  SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '?'
                        OR alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '*'
                        OR alteration ilike  '%' || substring(variant_on_gene from get_variant_pattern()) ||'%'
                        OR alteration  ilike variant_on_gene
                        OR alteration ilike variant_on_protein
                        OR (exonic_classification = 'stopgain' AND alteration ilike 'Truncating Mutations')
                        OR (exon IS NOT NULL AND alteration ilike '%'|| exon || '%')
                        OR alteration ilike   'Single Nucleotide Polymorphism'
                        OR alteration ilike 'act mut'
                        OR alteration ilike 'inact mut'
                        OR alteration ilike '%mutation%'
                        OR alteration ilike 'Non-mutated'
                    )
                          ORDER BY effect
                );
        ELSE return null;
        END IF;
    END IF;
    IF(tag = 'SV') THEN
        return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations_svs WHERE
                biomarker = gene_ AND (
                        alteration ilike 'act mut'
                    OR alteration ilike 'inact mut'
                    OR alteration ilike '%mutation%'
                    OR alteration ilike 'Non-mutated'
                    OR alteration ilike 'rearrange'
                    OR (fusion_gene IS NOT NULL AND alteration ilike 'fusion')
                    OR (fusion_gene IS NOT NULL AND alteration ilike 'fusions')
                    OR (fusion_gene IS NOT NULL AND alteration ilike '%'||gene_||'%' AND
                        regexp_split_to_array(replace(alteration,'-',' - '),' ') && fusion_gene  )
                )
                     ORDER BY effect);
    END IF;
    IF(tag = 'CNV') THEN
        return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations_cnvs WHERE
                biomarker = gene_ AND (
                        alteration ilike 'act mut'
                    OR alteration ilike 'inact mut'
                    OR alteration ilike 'Non-mutated'
                    OR alteration ilike '%mutation%'
                    OR (tcn_ploidy_ratio > 2.5 and (alteration ilike 'amp' OR alteration ilike 'amplification'))
                    OR  (cnv_type ilike 'DUP;AMP' and (alteration ilike 'amp' OR alteration ilike 'amplification'))
                    OR  (cnv_type ilike 'DEL' and (alteration ilike 'del' OR alteration ilike 'deletion'))
                    OR  (cnv_type ilike 'HomoDEL' and (alteration ilike 'del' OR alteration ilike 'deletion'))
                    OR  (cnv_type ilike 'LOH' and alteration ilike 'LOH')
                ) ORDER BY effect);
    END IF;
    IF(tag = 'Fusion') THEN
        return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations_fusions WHERE
                biomarker = gene_ AND (
                        alteration ilike 'act mut'
                    OR alteration ilike 'inact mut'
                    OR alteration ilike '%mutation%'
                    OR alteration ilike 'fusion'
                    OR alteration ilike 'fusions'
                    OR alteration ilike 'Non-mutated'
                    OR (alteration ilike '%' || gene_ || '%' AND
                        regexp_split_to_array(replace(alteration, '-', ' - '), ' ') && fusion_gene)
                ) ORDER BY effect);
    END IF;
    IF(tag = 'RNA') THEN
        return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations_rna WHERE
                biomarker  = gene_ AND (
                        alteration ilike 'wild%type'
                    OR alteration ilike 'Non-mutated'
                    OR (foldchange <= 0.3 AND alteration ilike 'loss')
                    OR (foldchange <= 0.3 AND alteration ilike 'dec%exp%')
                    OR (rpkm < 1 AND alteration ilike 'negative')
                    OR (rpkm >= 1 AND alteration ilike 'positive')
                    OR (foldchange > 2 AND alteration ilike 'over%exp%')
                    OR (zscore > 2 AND alteration ilike 'over%exp%')
                ) ORDER BY effect);
    END IF;
    return ARRAY(SELECT DISTINCT effect FROM kc.distinct_effect_informations WHERE biomarker = gene_ ORDER BY effect);
end;
$$;

create  or replace function get_drugs(gene_ varchar, tag varchar, variant_on_protein  varchar, variant_on_gene varchar, fusion_gene text[])
    returns varchar[]
    language plpgsql
as
$$
declare
    variant_on_protein_list varchar[];
    variant_on_gene_list varchar[];
    gene_list varchar[];
begin
    IF(gene_ IS NULL)THEN return null; END IF;
    IF(tag IS NULL)THEN return ARRAY(SELECT DISTINCT drug FROM kc.distinct_drug_informations WHERE biomarker = gene_ ORDER BY drug); END IF;
    IF(tag = 'SNV' OR tag = 'Indel' OR tag = 'MNV' OR tag = 'gSmVs' OR tag = 'SNV Germline' OR tag = 'Indel Germline') THEN
        IF(variant_on_protein IS NOT NULL OR variant_on_gene IS NOT NULL) THEN
            IF(variant_on_protein IS NOT NULL)  THEN
                IF(variant_on_protein ~* '(((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+[VADEGFLSYCWPHQRIMTNKX\*]?((del\w*)|(fs(\d)?)|(ins\w*)|(dup\w*))?($|\s|)))')
                THEN
                    variant_on_protein_list =
                                        ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#')) THEN '00P- ' ELSE '' END) ||   drug)
                                              FROM kc.distinct_drug_informations_variants WHERE biomarker = gene_ ORDER BY
                                                  ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#')) THEN '00P- ' ELSE '' END) ||   drug))
                                        ||
                                        ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '?') THEN '00P- ' ELSE '' END) ||   drug)
                                              FROM kc.distinct_drug_informations_variants WHERE biomarker = gene_ ORDER BY
                                                  ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '?') THEN '00P- ' ELSE '' END) ||   drug))
                                    ||
                                        ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '*') THEN '00P- ' ELSE '' END) ||   drug)
                                              FROM kc.distinct_drug_informations_variants WHERE biomarker = gene_ ORDER BY
                                                  ((CASE WHEN (alteration ilike SUBSTRING(variant_on_protein FROM '#"((p\.)?[VADEGFLSYCWPHQRIMTNK]\d+)#"' FOR '#') || '*') THEN '00P- ' ELSE '' END) ||   drug))
                                || ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike '%' || variant_on_protein|| '%') THEN '00P- ' ELSE '' END) ||   drug)
                                         FROM kc.distinct_drug_informations_variants WHERE
                                                 biomarker = gene_ ORDER BY
                                             ((CASE WHEN (alteration ilike '%' || variant_on_protein|| '%') THEN '00P- ' ELSE '' END) ||   drug ))
                    ;
                ELSE
                    variant_on_protein_list =  ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike '%' || variant_on_protein|| '%') THEN '00P- ' ELSE '' END) ||   drug)
                                                     FROM kc.distinct_drug_informations_variants WHERE  biomarker = gene_ ORDER BY
                                                         ((CASE WHEN (alteration ilike '%' || variant_on_protein|| '%') THEN '00P- ' ELSE '' END) ||   drug ));
                END IF;
            ELSE variant_on_gene_list = array[]::VARCHAR[];
            END IF;
            IF (variant_on_gene IS NOT NULL)
            THEN
                variant_on_gene_list= ARRAY(SELECT DISTINCT ((CASE WHEN (alteration ilike '%' || variant_on_gene|| '%') THEN '00C- ' ELSE '' END) ||   drug)
                                            FROM kc.distinct_drug_informations_variants WHERE biomarker = gene_ ORDER BY ((CASE WHEN (alteration ilike '%' || variant_on_gene|| '%') THEN '00C- ' ELSE '' END) ||   drug ));
            ELSE variant_on_gene_list = array[]::VARCHAR[];
            END IF;
        ELSE
            gene_list =ARRAY(SELECT DISTINCT  drug  FROM kc.distinct_drug_informations_variants WHERE biomarker = gene_ ORDER BY  drug );
        END IF;
        return array_unique(variant_on_protein_list || variant_on_gene_list || gene_list);
    END IF;
    IF(tag = 'SV') THEN
        IF fusion_gene IS NOT NULL THEN
            return ARRAY(SELECT DISTINCT (CASE WHEN fusion = ANY(fusion_gene)  THEN '00F- ' ELSE '' END ) || drug FROM kc.distinct_drug_informations_svs
                         WHERE     biomarker = gene_ ORDER BY (CASE WHEN fusion = ANY(fusion_gene)  THEN '00F- ' ELSE '' END ) || drug);
        ELSE
            return ARRAY(SELECT DISTINCT drug FROM kc.distinct_drug_informations_svs WHERE biomarker = gene_ ORDER BY drug);
        END IF;
    END IF;
    IF(tag = 'CNV') THEN
        return ARRAY(SELECT DISTINCT (CASE WHEN alteration ilike '%amplification%' OR alteration ilike '%amp%' THEN '00A- ' ELSE '' END ) || drug
                     FROM kc.distinct_drug_informations_cnvs WHERE biomarker = gene_
                     ORDER BY (CASE WHEN alteration ilike '%amplification%' OR alteration ilike '%amp%' THEN '00A- ' ELSE '' END ) || drug);
    END IF;
    IF(tag = 'Fusion') THEN
        IF fusion_gene IS NOT NULL THEN
            return ARRAY(SELECT DISTINCT (CASE WHEN fusion = ANY(fusion_gene) THEN '00F- ' ELSE '' END ) || drug FROM kc.distinct_drug_informations_fusions WHERE
                    biomarker = gene_ ORDER BY (CASE WHEN fusion = ANY(fusion_gene)  THEN '00F- ' ELSE '' END ) || drug);
        ELSE
            return ARRAY(SELECT DISTINCT drug FROM kc.distinct_drug_informations_fusions WHERE biomarker = gene_ ORDER BY drug);
        END IF;
    END IF;
    IF(tag = 'RNA') THEN
        return ARRAY(SELECT DISTINCT drug FROM kc.distinct_drug_informations_rna WHERE  biomarker = gene_ ORDER BY drug);
    END IF;

    return ARRAY(SELECT DISTINCT drug FROM kc.distinct_drug_informations WHERE biomarker = gene_ ORDER BY drug);
end;
$$;

create  or replace function get_knowledgebases(biomarker_ varchar, tag varchar)
    returns varchar[]
    language plpgsql
as
$$
declare
begin
    IF(biomarker_ IS NULL)THEN return null; END IF;
    return array_unique(
                        ARRAY(SELECT DISTINCT knowledge_base FROM kc.distinct_drug_informations WHERE tag = ANY (tags) AND biomarker = biomarker_ ORDER BY knowledge_base)
                    || ARRAY(SELECT DISTINCT knowledge_base FROM kc.distinct_effect_informations WHERE tag = ANY (tags) AND biomarker = biomarker_ ORDER BY knowledge_base)
                || ARRAY(SELECT DISTINCT knowledge_base FROM kc.distinct_pathway_descriptions WHERE  gene = biomarker_ ORDER BY knowledge_base)
        );
end;
$$;

DROP MATERIALIZED VIEW IF EXISTS kc.distinct_evidence_level_by_gene CASCADE;
CREATE MATERIALIZED VIEW kc.distinct_evidence_level_by_gene AS (
                                                               SELECT DISTINCT biomarker, tags,
                                                                               evidence_level, evidence_level_source, level_of_evidence_text, level_of_evidence_score
                                                               FROM kc.distinct_drug_informations AS drug WHERE evidence_level IS NOT NULL
                                                               UNION
                                                               SELECT DISTINCT biomarker, tags,
                                                                               evidence_level, evidence_level_source, level_of_evidence_text, level_of_evidence_score
                                                               FROM kc.distinct_effect_informations AS effect WHERE evidence_level IS NOT NULL
                                                                   );
CREATE UNIQUE INDEX IF NOT EXISTS distinct_evidence_level_by_gene_unique_index    ON kc.distinct_evidence_level_by_gene (biomarker,tags,evidence_level);
CREATE  INDEX IF NOT EXISTS distinct_evidence_level_by_gene_biomarker_index    ON kc.distinct_evidence_level_by_gene (biomarker);
CREATE  INDEX IF NOT EXISTS distinct_evidence_level_by_gene_tags_index    ON kc.distinct_evidence_level_by_gene (tags);

CREATE OR REPLACE FUNCTION get_highest_evidence_level(gene_ varchar, tag varchar)
    returns jsonb
    language plpgsql
as
$$
declare
begin
    IF gene_ IS NULL THEN  return null; END IF;
    IF(tag IS NULL)THEN return
        (SELECT
             jsonb_build_object(
                     'evidence_level', evidence_level,
                     'score', level_of_evidence_score,
                         'source', evidence_level_source,
                         'text', level_of_evidence_text
                 )
         from (SELECT DISTINCT level_of_evidence_text,
                               evidence_level_source,
                               evidence_level,
                               level_of_evidence_score
               FROM kc.distinct_evidence_level_by_gene
               WHERE level_of_evidence_score IS NOT NULL
                 AND biomarker = gene_
               ORDER BY level_of_evidence_score DESC
               LIMIT 1) AS nr_1);
    END IF;
    return (SELECT
                jsonb_build_object(
                        'evidence_level', evidence_level,
                        'score', level_of_evidence_score,
                    'source', evidence_level_source,
                    'text', level_of_evidence_text
                    )
            from (SELECT DISTINCT level_of_evidence_text,
                                  evidence_level_source,
                                  evidence_level,
                                  level_of_evidence_score
                  FROM kc.distinct_evidence_level_by_gene
                  WHERE level_of_evidence_score IS NOT NULL
                    AND biomarker = gene_ AND tag = ANY(tags::text[])
                  ORDER BY level_of_evidence_score DESC
                  LIMIT 1) AS nr_1);
end;
$$;

CREATE TABLE IF NOT EXISTS kc.genomic_overview(
                                                  id uuid not null,
                                                  pid varchar(32) not null,
                                                  gene varchar(128),
                                                  sample varchar(64) not null,
                                                  alterations jsonb,
                                                  knowledgebases varchar(64)[],
                                                  evidence_level jsonb,
                                                  entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                                  PRIMARY KEY (id,pid, gene,sample),
                                                  FOREIGN KEY (pid) REFERENCES kc.patients(pid)
                                                      ON DELETE CASCADE,
                                                  FOREIGN KEY (sample) REFERENCES kc.samples(sample)
                                                      ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS genomic_overview_pid_index ON kc.genomic_overview(pid);
CREATE INDEX IF NOT EXISTS genomic_overview_sample_index ON kc.genomic_overview(sample);
CREATE INDEX IF NOT EXISTS genomic_overview_gene_index ON kc.genomic_overview(gene);


CREATE TABLE IF NOT EXISTS kc.platypus_germline_indel(
                                                id UUID NOT NULL,
                                                pid varchar(32) not null,
                                                sample			varchar(64) not null,
                                                ref_genome			varchar(16),
                                                gene VARCHAR(128) NOT NULL,
                                                gene_partner VARCHAR(128)[],
                                                partner_nr UUID,
                                                transcripts JSONB[],
                                                exonic_classification VARCHAR(256),
                                                chrom VARCHAR(128),
                                                position INTEGER,
                                                base_alt VARCHAR(256),
                                                base_ref VARCHAR(256),
                                                tumor_rna_af NUMERIC,
                                                tumor_dna_af NUMERIC,
                                                control_dna_af NUMERIC,
                                                dbsnp VARCHAR(4096),
                                                filter VARCHAR(256),
                                                classification VARCHAR(256),
                                                confidence INTEGER,
                                                annovar_function VARCHAR(4096),
                                                documentation_date TIMESTAMP,
                                                entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                                PRIMARY KEY (id, gene),
                                                FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS platypus_germline_indel_pid_index ON kc.platypus_germline_indel (pid);
CREATE INDEX IF NOT EXISTS platypus_germline_indel_sample_index ON kc.platypus_germline_indel(sample);

CREATE TABLE IF NOT EXISTS kc.platypus_indel
(
    id                    uuid                                not null,
    pid                   varchar(32)                         not null
    references kc.patients
    on delete cascade,
    sample                varchar(64)                         not null,
    ref_genome            varchar(16),
    gene                  varchar(128)                        not null,
    gene_partner          varchar(128)[],
    partner_nr            uuid,
    transcripts           jsonb[],
    exonic_classification varchar(256),
    chrom                 varchar(128),
    position              integer,
    base_alt              varchar(256),
    base_ref              varchar(256),
    tumor_rna_af          numeric,
    tumor_dna_af          numeric,
    dbsnp                 varchar(4096),
    filter                varchar(256),
    classification        varchar(256),
    confidence            integer,
    annovar_function      varchar(4096),
    documentation_date    timestamp,
    entry_date            timestamp default CURRENT_TIMESTAMP not null,
    primary key (id, gene)
    );
CREATE INDEX IF NOT EXISTS platypus_indel_pid_index ON kc.platypus_indel (pid);
CREATE INDEX IF NOT EXISTS platypus_indel_sample_index ON kc.platypus_indel(sample);

CREATE TABLE IF NOT EXISTS kc.mpileup_snv(
                                                         id UUID NOT NULL,
                                                         pid VARCHAR(32) NOT NULL,
                                                         ref_genome			varchar(16),
                                                         sample VARCHAR(64) NOT NULL,
                                                         gene VARCHAR(128) NOT NULL,
                                                         gene_partner VARCHAR(128)[],
                                                         partner_nr UUID,
                                                         transcripts JSONB[],
                                                         exonic_classification VARCHAR(256),
                                                         chrom VARCHAR(128),
                                                         tumor_rna_af NUMERIC,
                                                         tumor_dna_af NUMERIC,
                                                         base_alt VARCHAR(256),
                                                         base_ref VARCHAR(256),
                                                         reclassification VARCHAR(256),
                                                         confidence INTEGER,
                                                         dbsnp VARCHAR(4096),
                                                         filter VARCHAR(256),
                                                         position INTEGER,
                                                         annovar_function VARCHAR(4096),
                                                         documentation_date TIMESTAMP,
                                                         entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                                         PRIMARY KEY (id, gene),
                                                         FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mpileup_snv_pid_index ON kc.mpileup_snv (pid);
CREATE INDEX IF NOT EXISTS mpileup_snv_sample_index ON kc.mpileup_snv(sample);

CREATE TABLE IF NOT EXISTS kc.mpileup_germline_snv(
                                             id UUID NOT NULL,
                                             pid VARCHAR(32) NOT NULL,
                                             sample VARCHAR(64) NOT NULL,
                                             ref_genome			varchar(16),
                                             gene VARCHAR(128) NOT NULL,
                                             gene_partner VARCHAR(128)[],
                                             partner_nr UUID,
                                             transcripts JSONB[],
                                             exonic_classification VARCHAR(256),
                                             chrom VARCHAR(128),
                                             position INTEGER,
                                             base_alt VARCHAR(256),
                                             base_ref VARCHAR(256),
                                             tumor_rna_af NUMERIC,
                                             tumor_dna_af NUMERIC,
                                             control_dna_af NUMERIC,
                                             reclassification VARCHAR(256),
                                             confidence INTEGER,
                                             dbsnp VARCHAR(4096),
                                             filter VARCHAR(256),
                                             annovar_function VARCHAR(4096),
                                             documentation_date TIMESTAMP,
                                             entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                             PRIMARY KEY (id, gene),
                                             FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mpileup_germline_snv_pid_index ON kc.mpileup_germline_snv (pid);
CREATE INDEX IF NOT EXISTS mpileup_germline_snv_sample_index ON kc.mpileup_germline_snv(sample);

CREATE TABLE IF NOT EXISTS kc.platypus_gsmvs(
                                                      id UUID NOT NULL,
                                                      pid VARCHAR(32) NOT NULL,
                                                      sample VARCHAR(64) NOT NULL,
                                                      ref_genome			varchar(16),
                                                      gene VARCHAR(128) NOT NULL,
                                                      gene_partner VARCHAR(128)[],
                                                      partner_nr UUID,
                                                      transcripts JSONB[],
                                                      tumor_dna_af NUMERIC,
                                                      control_dna_af NUMERIC,
                                                      tumor_rna_af NUMERIC,
                                                      vep_most_severe_consequence VARCHAR(256),
                                                      charger_score VARCHAR(256),
                                                      charger_summary VARCHAR(4096),
                                                      clinvar_pathogenicity VARCHAR(256),
                                                      all_functional_consensus VARCHAR(1028),
                                                      cadd_phred VARCHAR(256),
                                                      impact VARCHAR(256),
                                                      charger_classification VARCHAR(256),
                                                      rna_variant_expression VARCHAR(256),
                                                      max_gnom_ad_af VARCHAR(256),
                                                      base_ref VARCHAR(256),
                                                      base_alt VARCHAR(256),
                                                      acmg_classification VARCHAR(256),
                                                      variant_classification VARCHAR(256),
                                                      filter VARCHAR(256),
                                                      clinvar_traits VARCHAR(4096),
                                                      chromosome VARCHAR(128),
                                                      position INTEGER,
                                                      variant_on_gene VARCHAR(256),
                                                      variant_on_protein VARCHAR(256),
                                                      documentation_date TIMESTAMP,
                                                      entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                                      PRIMARY KEY (id, gene),
                                                      FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS platypus_gsmvs_pid_index ON kc.platypus_gsmvs (pid);
CREATE INDEX IF NOT EXISTS platypus_gsmvs_sample_index ON kc.platypus_gsmvs(sample);

CREATE TABLE IF NOT EXISTS kc.maf_mutations(
                                                id UUID NOT NULL,
                                                pid VARCHAR(32) NOT NULL,
                                                sample VARCHAR(64) NOT NULL,
                                                ref_genome			varchar(16),
                                                gene VARCHAR(128) NOT NULL,
                                                gene_partner VARCHAR(128)[],
                                                partner_nr UUID,
                                                transcripts JSONB[],
                                                variant_classification VARCHAR(1028),
                                                    chromosome VARCHAR(128),
                                                    variant_type VARCHAR(32),
                                                    start INTEGER,
                                                    "end" INTEGER,
                                                    ref_seq VARCHAR(1028),
                                                    ref_allele VARCHAR(1028),
                                                    tumor_seq_allele_1 VARCHAR(1028),
                                                    tumor_seq_allele_2 VARCHAR(1028),
                                                    variant_on_gene VARCHAR(256),
                                                    variant_on_protein VARCHAR(256),
                                                    n_depth INTEGER,
                                                    t_depth INTEGER,
                                                    allele_frequency NUMERIC,
                                                    protein_position VARCHAR(1028),
                                                    codons VARCHAR(1028),
                                                    strand VARCHAR(8),
                                                    consequence VARCHAR(1028),
                                                    dbsnp VARCHAR(4096),
                                                documentation_date TIMESTAMP,
                                                entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                                PRIMARY KEY (id, gene),
                                                FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS maf_mutations_pid_index ON kc.maf_mutations (pid);
CREATE INDEX IF NOT EXISTS maf_mutations_sample_index ON kc.maf_mutations(sample);

CREATE TABLE IF NOT EXISTS kc.arriba_fusion(
                                               id UUID NOT NULL,
                                               pid VARCHAR(32) NOT NULL,
                                               sample VARCHAR(64) NOT NULL,
                                               ref_genome			varchar(16),
                                               gene VARCHAR(128) NOT NULL,
                                               gene_partner VARCHAR(128)[],
                                               partner_nr UUID,
                                               gene_fusion VARCHAR(128)[],
                                               fusion_nr VARCHAR(32),
                                               chromosome VARCHAR(128),
                                               start INTEGER,
                                               "end" INTEGER,
                                               breakpoint INTEGER,
                                                   reads INTEGER,
                                                   strand VARCHAR(8),
                                               documentation_date TIMESTAMP,
                                               entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                               PRIMARY KEY (id, gene),
                                               FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS arriba_fusion_pid_index ON kc.arriba_fusion (pid);
CREATE INDEX IF NOT EXISTS arriba_fusion_sample_index ON kc.arriba_fusion(sample);

CREATE TABLE IF NOT EXISTS kc.fusions(
                                               id UUID NOT NULL,
                                               pid VARCHAR(32) NOT NULL,
                                               sample VARCHAR(64) NOT NULL,
                                               ref_genome			varchar(16),
                                               gene VARCHAR(128) NOT NULL,
                                               gene_number VARCHAR(8),
                                               pipeline                     varchar(64),
                                               chromosome_1			varchar(128),
                                               chromosome_2			varchar(128),
                                               breakpoint_1                 integer,
                                               breakpoint_2                 integer,
                                               closest_genomic_breakpoint_1 varchar(64),
                                               closest_genomic_breakpoint_2 varchar(64),
                                               confidence                   varchar(64),
                                               coverage_1                   integer,
                                               coverage_2                   integer,
                                               direction_1                  varchar(64),
                                               direction_2                  varchar(64),
                                               discordant_mates             integer,
                                               filters                      varchar(256),
                                               fusion_transcript            varchar(2058),
                                               peptide_sequence             varchar(2058),
                                               read_identifiers             varchar(2058),
                                               reading_frame                varchar(128),
                                               retained_protein_domains     varchar(2058),
                                               site_1                       varchar(128),
                                               site_2                       varchar(128),
                                               split_reads_1                integer,
                                               split_reads_2                integer,
                                               strand_1                     varchar(8),
                                               strand_2                     varchar(8),
                                               tags                         varchar(128),
                                               transcript_id_1              varchar(128),
                                               transcript_id_2              varchar(128),
                                               type                         varchar(128),
                                               gene_fusion   varchar(128)[],
                                                   fusion_nr   varchar(64),
                                                   gene_partner   varchar(128)[],
                                                   partner_nr   varchar(64),
                                                   documentation_date TIMESTAMP,
                                               entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                               PRIMARY KEY (id, gene),
                                               FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS fusions_pid_index ON kc.fusions (pid);
CREATE INDEX IF NOT EXISTS fusions_sample_index ON kc.fusions(sample);

CREATE TABLE IF NOT EXISTS kc.sophia_sv(
                                         id UUID NOT NULL,
                                         pid VARCHAR(32) NOT NULL,
                                         sample VARCHAR(64)  NOT NULL,
                                         ref_genome			varchar(16),
                                         gene VARCHAR(128) NOT NULL,
                                         sv_type				varchar(32),
                                         gene_number VARCHAR(8),
                                         gene_fusion   varchar(128)[],
                                         fusion_nr   varchar(64),
                                         gene_partner   varchar(128)[],
                                         partner_nr   varchar(64),
                                         chromosome_1                 varchar(128),
                                         chromosome_2                 varchar(128),
                                         position_1                 integer,
                                         position_2                 integer,
                                         event_score                     integer,
                                         direct_fusion_candidates varchar(4096),
                                         event_size integer,
                                         documentation_date TIMESTAMP,
                                         entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                         PRIMARY KEY (id, gene),
                                         FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS sophia_sv_pid_index ON kc.sophia_sv (pid);
CREATE INDEX IF NOT EXISTS sophia_sv_sample_index ON kc.sophia_sv(sample);

CREATE TABLE IF NOT EXISTS kc.cnvkit_cnv(
                                           id UUID NOT NULL,
                                           pid VARCHAR(32) NOT NULL,
                                           sample VARCHAR(64)  NOT NULL,
                                           ref_genome			varchar(16),
                                           gene VARCHAR(128) NOT NULL,
                                           gene_partner   varchar(128)[],
                                           partner_nr   varchar(64),
                                           chromosome                 varchar(128),
                                           tcn                 numeric,
                                           cnv_type                   varchar(16)[],
                                           start                 integer,
                                           "end"                     integer,
                                           length integer,
                                           ploidy integer,
                                           documentation_date TIMESTAMP,
                                           entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                           PRIMARY KEY (id, gene),
                                           FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS cnvkit_cnv_pid_index ON kc.cnvkit_cnv (pid);
CREATE INDEX IF NOT EXISTS cnvkit_cnv_sample_index ON kc.cnvkit_cnv(sample);

CREATE TABLE IF NOT EXISTS kc.aceseq_cnv(
                                            id UUID NOT NULL,
                                            pid VARCHAR(32) NOT NULL,
                                            sample VARCHAR(64) NOT NULL,
                                            ref_genome			varchar(16),
                                            gene VARCHAR(128) NOT NULL,
                                            gene_partner   varchar(128)[],
                                            partner_nr   varchar(64),
                                            chromosome                 varchar(128),
                                            tcn                 numeric,
                                            cnv_type                 varchar(16)[],
                                            start                 integer,
                                            "end"                     integer,
                                            length integer,
                                            ploidy integer,
    bp_genes varchar(4048),
                                            documentation_date TIMESTAMP,
                                            entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                            PRIMARY KEY (id, gene),
                                            FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS aceseq_cnv_pid_index ON kc.aceseq_cnv (pid);
CREATE INDEX IF NOT EXISTS aceseq_cnv_sample_index ON kc.aceseq_cnv(sample);

CREATE TABLE IF NOT EXISTS kc.bedtools_rpkm(
                                            id UUID NOT NULL,
                                            pid VARCHAR(32) NOT NULL,
                                            sample VARCHAR(64) NOT NULL,
                                            ref_genome			varchar(16),
                                            gene VARCHAR(128) NOT NULL,
                                            fold_change                 numeric,
                                            z_score                 numeric,
                                            expression                 numeric,
                                            rpkm_rank                 integer,
                                            reference_cohort VARCHAR(16),
                                            documentation_date TIMESTAMP,
                                            entry_date TIMESTAMP NOT NULL DEFAULT current_timestamp,
                                            PRIMARY KEY (id, gene),
                                            FOREIGN KEY (pid) REFERENCES kc.patients (pid) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS bedtools_rpkm_pid_index ON kc.bedtools_rpkm (pid);
CREATE INDEX IF NOT EXISTS bedtools_rpkm_sample_index ON kc.bedtools_rpkm(sample);

CREATE TABLE IF NOT EXISTS kc.generic_genetic_biomarker(
                                                           id uuid unique not null,
                                                           pid varchar(32) not null,
                                                           sample			varchar(64) not null,
                                                           gene varchar(128),
                                                           alterations jsonb,
                                                           entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                                           PRIMARY KEY (id,gene),
                                                           FOREIGN KEY (pid) REFERENCES kc.patients(pid)
                                                               ON DELETE CASCADE,
                                                           FOREIGN KEY (sample) REFERENCES kc.samples(sample)
                                                               ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS generic_genetic_biomarker_pid_index ON kc.generic_genetic_biomarker (pid);
CREATE INDEX IF NOT EXISTS generic_genetic_biomarker_sample_index ON kc.generic_genetic_biomarker(sample);

DROP MATERIALIZED VIEW IF EXISTS kc.fusions_overview CASCADE;
CREATE MATERIALIZED VIEW  kc.fusions_overview AS (
                                                 SELECT DISTINCT *,(alterations ->> 'fusion_nr') AS fusion_nr FROM kc.genomic_overview WHERE (alterations ->> 'fusion_nr') IS NOT NULL ORDER BY pid
                                                     );
CREATE INDEX IF NOT EXISTS fusions_overview_pid_index ON kc.fusions_overview (pid);
CREATE UNIQUE INDEX IF NOT EXISTS fusions_overview_unique_index ON kc.fusions_overview (id,gene);
CLUSTER kc.fusions_overview USING fusions_overview_pid_index;

DROP MATERIALIZED VIEW IF EXISTS kc.germlines CASCADE;
CREATE MATERIALIZED VIEW  kc.germlines AS (
 SELECT DISTINCT * FROM kc.genomic_overview WHERE (alterations ->> 'type') = 'gsmvs'
                                               OR (alterations ->> 'type') ilike '%germline%' ORDER BY pid
                                              );
CREATE INDEX IF NOT EXISTS germlines_pid_index ON kc.germlines (pid);
CREATE UNIQUE INDEX IF NOT EXISTS germlines_unique_index ON kc.germlines (id,gene);
CLUSTER kc.germlines USING germlines_pid_index;

DROP MATERIALIZED VIEW IF EXISTS kc.important_genes CASCADE;
CREATE MATERIALIZED VIEW  kc.important_genes AS
(
SELECT gene,
       array_agg(DISTINCT type) FILTER (WHERE type IS NOT NULL)         AS important_genes_type
FROM  kc_wdb.important_genes
GROUP BY gene
);
CREATE UNIQUE INDEX IF NOT EXISTS important_genes_unique_index ON kc.important_genes (gene);

-- Aggregate to accumulate varchar arrays -
DROP AGGREGATE IF EXISTS array_accum_varchar(varchar[]) CASCADE;
CREATE AGGREGATE array_accum_varchar (varchar[]) (
    sfunc = array_cat,
    stype = varchar[],
    initcond = '{}'
    );

-- Gene Summary --
DROP MATERIALIZED VIEW IF EXISTS kc.gene_summary CASCADE;
CREATE MATERIALIZED VIEW  kc.gene_summary AS (
   SELECT pid, gene_summary_simple.gene, ids, alterations_overview,type, important_genes_type, samples, knowledgebases, evidence_level,
    (
    (CASE WHEN knowledgebases IS NOT NULL AND array_length(knowledgebases, 1) > 0 THEN 100 ELSE 0 END)
    + (CASE
    WHEN ('RNA' = ANY (type) AND (
    'CNV' = ANY (type)
    OR 'Fusion' = ANY (type)
    OR 'SV' = ANY (type)
    OR 'SNV' = ANY (type)
    OR 'INDEL' = ANY (type)
    OR 'Indel Germline' = ANY (type)
    OR 'SNV Germline' = ANY (type)
    )) THEN 10
    ELSE 0 END)
    )
    * (
    CASE WHEN evidence_level IS NOT NULL THEN ((evidence_level->>'score')::numeric)/1000 ELSE 0 END
    )
    * (CASE WHEN  'GOIs' =ANY(type)  THEN  1 ELSE 0.8 END)
AS score,
    entry_date
        FROM (
                 SELECT pid,
                        go.gene,
                        array_unique(array_agg(DISTINCT sample))                      AS samples,
                        array_agg(DISTINCT id)   AS ids,
                        array_agg(DISTINCT (alterations ->> 'type'))   AS type,
                        array_agg(DISTINCT alterations)    FILTER (WHERE alterations IS NOT NULL)         AS alterations_overview,
                        (array_agg(evidence_level ORDER BY (evidence_level->>'score')::integer DESC) FILTER (WHERE evidence_level IS NOT NULL))[1]   AS evidence_level,
                        array_unique(array_accum_varchar(knowledgebases))          AS knowledgebases,
                        MAX(entry_date)          AS entry_date
                 FROM kc.genomic_overview AS go
                 GROUP BY pid, go.gene
             ) AS gene_summary_simple
        LEFT JOIN  kc.important_genes AS ig ON gene_summary_simple.gene = ig.gene
);
CREATE UNIQUE INDEX IF NOT EXISTS gene_summary_unique_index ON kc.gene_summary (pid,score DESC,gene);
CREATE INDEX IF NOT EXISTS gene_summary_important_genes_type_index ON kc.gene_summary (important_genes_type);

-- Gene Summary Druggable--
DROP VIEW IF EXISTS kc.gene_summary_goi_druggable CASCADE;
CREATE VIEW  kc.gene_summary_goi_druggable AS (
                                                           SELECT *
                                                           FROM kc.gene_summary
                                                           WHERE 'Genes from Druggable Lesions' =ANY(important_genes_type)
                                                               );

-- Gene Summary GOI Expression--
DROP VIEW IF EXISTS kc.gene_summary_goi_expression CASCADE;
CREATE VIEW  kc.gene_summary_goi_expression AS (
                                                            SELECT *
                                                            FROM kc.gene_summary
                                                            WHERE 'GOIs for Expressions' =ANY(important_genes_type)
                                                                );

-- Gene Summary Cancer Gene Census--
DROP VIEW IF EXISTS kc.gene_summary_cancer_gene_census CASCADE;
CREATE VIEW  kc.gene_summary_cancer_gene_census AS (
                                                                SELECT *
                                                                FROM kc.gene_summary
                                                                WHERE 'Cancer Gene Census from COSMIC' =ANY(important_genes_type)
                                                                  );

-- Gene Summary Genes with Hits--
DROP VIEW IF EXISTS kc.gene_summary_genes_with_hits CASCADE;
CREATE VIEW  kc.gene_summary_genes_with_hits AS (
                                                             SELECT
g.pid, g.gene, g.ids,g.alterations_overview,g.type,g.important_genes_type, g.samples, g.knowledgebases, g.evidence_level, g.score, g.entry_date
                                                             FROM kc.gene_summary AS g
                                                                      INNER JOIN kc.basket_geneswithhits AS gwh ON g.gene = gwh.gene AND gwh.pid = g.pid
                                                                 );

-- Gene Summary Actionable Genes from OncoKB--
DROP VIEW IF EXISTS kc.gene_summary_actionable CASCADE;
CREATE VIEW  kc.gene_summary_actionable AS (
                                                        SELECT *
                                                        FROM kc.gene_summary
                                                        WHERE 'Actionable Genes from OncoKB' =ANY(important_genes_type)
                                                            );

-- Limited genes--
DROP MATERIALIZED VIEW IF EXISTS kc.gene_summary_limited CASCADE;
CREATE MATERIALIZED VIEW  kc.gene_summary_limited AS (
SELECT * FROM kc.gene_summary AS gs
                                                     WHERE
      array['GOIs for Expressions','Cancer Gene Census from COSMIC', 'Genes from Druggable Lesions', 'Baskets']::varchar[] && important_genes_type
                                                        OR
                                                         gene IN (SELECT gene FROM kc.basket_geneswithhits AS basket WHERE basket.pid = gs.pid)
                                                         );
CREATE UNIQUE INDEX IF NOT EXISTS gene_summary_limited_unique_index ON kc.gene_summary_limited (pid,score DESC,gene);
CREATE INDEX IF NOT EXISTS gene_summary_limited_important_genes_type_index ON kc.gene_summary_limited (important_genes_type);

-- Presentation table --
CREATE TABLE IF NOT EXISTS kc.presentations(
                                               pid     varchar             not null constraint presentations_pk primary key,
                                               finished   boolean              not null,
                                               "user"   varchar             not null,
                                               diagnosis   varchar           ,
                                               morphology   varchar           ,
                                               topology   varchar           ,
                                               analysis   varchar           ,
                                               additional_information   varchar           ,
                                               comment   varchar           ,
                                               presentation_genes   json             not null,
                                               date  timestamp default CURRENT_TIMESTAMP not null
);

-- Recommendation table --
create table IF NOT EXISTS kc.biomarker_data
(
    id                uuid                                not null
        constraint biomarker_data_pk
            primary key,
    pid               varchar                             not null,
    used              boolean                             not null,
    "user"            varchar                             not null,
    validated         boolean,
    validation_user   varchar,
    validation_date   timestamp,
    biomarker_entries json                                not null,
    timestamp         timestamp default CURRENT_TIMESTAMP not null,
    external_id       uuid,
    name              varchar(4096)
);
CREATE INDEX IF NOT EXISTS biomarker_data_pid_index ON kc.biomarker_data (pid);
CLUSTER kc.biomarker_data USING biomarker_data_pid_index;

CREATE TABLE IF NOT EXISTS kc.biomarker_data_history(
                                                        id uuid not null,
                                                        pid     varchar             not null,
                                                        action     varchar             not null,
                                                        used   boolean              not null,
                                                        "user"   varchar             not null,
                                                        validated   boolean     ,
                                                        validation_user   varchar           ,
                                                        validation_date timestamp,
                                                        timestamp  timestamp default CURRENT_TIMESTAMP not null,
                                                        PRIMARY KEY(id,timestamp),
                                                        UNIQUE (id,timestamp)
);
CREATE INDEX IF NOT EXISTS biomarker_data_history_pid_index ON kc.biomarker_data_history (pid);
CREATE INDEX IF NOT EXISTS biomarker_data_history_id_index ON kc.biomarker_data_history (id);
CLUSTER kc.biomarker_data_history USING biomarker_data_history_id_index;

CREATE TABLE IF NOT EXISTS kc.recommendation_data(
                                                     id uuid not null constraint recommendation_data_pk primary key,
                                                     pid     varchar             not null,
                                                     "user"   varchar             not null,
                                                     "basket"   varchar             not null,
                                                     order_nr int not null,
                                                     priority int not null,
                                                     priority_index int not null,
                                                     "cumulated_evidence_level" varchar,
                                                     "free_text"   varchar          ,
                                                     selected bool not null,
                                                     drug_expression   json             not null,
                                                     timestamp  timestamp default CURRENT_TIMESTAMP not null
);
CREATE INDEX IF NOT EXISTS recommendation_data_pid_index ON kc.recommendation_data (pid);
CLUSTER kc.recommendation_data USING recommendation_data_pid_index;

CREATE TABLE IF NOT EXISTS kc.trial_data_in_recommendation(
                                                              trial_id uuid not null,
                                                              recommendation_data_id uuid not null,
                                                              timestamp  timestamp default CURRENT_TIMESTAMP not null,
                                                              PRIMARY KEY(trial_id,recommendation_data_id),
                                                              UNIQUE (trial_id,recommendation_data_id),
                                                              FOREIGN KEY (recommendation_data_id) REFERENCES kc."recommendation_data" (id) on delete cascade
);

CREATE TABLE IF NOT EXISTS kc.biomarker_recommendation_data(
                                                               biomarker_data_id uuid not null,
                                                               recommendation_data_id uuid not null,
                                                               pid     varchar             not null,
                                                               "user"   varchar             not null,
                                                               evidence_bases     json             not null,
                                                               timestamp  timestamp default CURRENT_TIMESTAMP not null,
                                                               PRIMARY KEY(biomarker_data_id,recommendation_data_id),
                                                               UNIQUE (biomarker_data_id,recommendation_data_id),
                                                               FOREIGN KEY (biomarker_data_id) REFERENCES kc.biomarker_data (id) on delete cascade,
                                                               FOREIGN KEY (recommendation_data_id) REFERENCES kc."recommendation_data" (id) on delete cascade
);
CREATE INDEX IF NOT EXISTS biomarker_recommendation_data_pid_index ON kc.biomarker_recommendation_data (pid);

CREATE TABLE IF NOT EXISTS kc.biomarker_in_recommendation(
                                                               biomarker_id uuid not null,
                                                               biomarker_version integer not null,
                                                               recommendation_data_id uuid not null,
                                                               pid     varchar             not null,
                                                               "user"   varchar             not null,
                                                               evidence_bases     json             not null,
                                                               timestamp  timestamp default CURRENT_TIMESTAMP not null,
                                                               PRIMARY KEY(biomarker_id,biomarker_version,recommendation_data_id),
                                                               UNIQUE (biomarker_id,biomarker_version,recommendation_data_id),
                                                               FOREIGN KEY (biomarker_id,biomarker_version) REFERENCES kc.biomarker (biomarker_id,biomarker_version) on delete cascade,
                                                               FOREIGN KEY (recommendation_data_id) REFERENCES kc."recommendation_data" (id) on delete cascade
);
CREATE INDEX IF NOT EXISTS biomarker_in_recommendation_pid_index ON kc.biomarker_in_recommendation (pid);

DROP VIEW IF EXISTS kc.patients_overview CASCADE;
CREATE VIEW kc.patients_overview AS (
                                    SELECT p.pid, birthdate AS birth_date,gender, site, p.applicant AS applicant,
                                           state,                                           CASE WHEN (
                                            true = ANY(ARRAY_AGG(DISTINCT patient_finished)))
                                                                                                     THEN true ELSE false END AS patient_finished,
                                           CASE WHEN (
                                                       'Closed' = ANY(ARRAY_AGG(DISTINCT mtb_state)) AND 'Open' != ANY(ARRAY_AGG(DISTINCT mtb_state))
                                               ) THEN true ELSE false END AS mtb_finished,
                                           array_agg(DISTINCT mtb) FILTER (WHERE mtb IS NOT NULL)    AS tumorboards,
                                           array_agg(DISTINCT sample) FILTER (WHERE sample IS NOT NULL)   AS samples,
                                           array_agg(DISTINCT diagnosis)  FILTER (WHERE diagnosis IS NOT NULL)   AS diagnosis,
                                           array_agg(DISTINCT morphology) FILTER (WHERE morphology IS NOT NULL)    AS morphologies,
                                           array_agg(DISTINCT lesion) FILTER (WHERE lesion IS NOT NULL)    AS lesions,
                                           array_agg(DISTINCT therapy) FILTER (WHERE therapy IS NOT NULL)    AS therapies,
                                        array_agg(DISTINCT clinical_parameter) FILTER (WHERE clinical_parameter IS NOT NULL)    AS clinical_parameter
                                    FROM kc.patients AS p
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls(jsonb_build_object(
                                            'pid', pid,
                                            'sample', sample,
                                            'sequencing', sequencing,
                                            'sequenced', sequenced,
                                            'documentation_date', documentation_date,
                                            'entry_date', entry_date
                                        )) AS sample FROM kc.samples) AS bs ON p.pid = bs.pid
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls (jsonb_build_object(
                                            'id', id,
                                            'pid', pid,
                                            'sample', sample,
                                            'diagnosis_value', diagnosis_value,
                                            'diagnosis_type', diagnosis_type,
                                            'entity', entity,
                                            'documentation_date', documentation_date,
                                            'entry_date', entry_date
                                        )) AS diagnosis FROM kc.diagnosis) AS d ON p.pid = d.pid
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls (jsonb_build_object(
                                            'id', id,
                                            'pid', pid,
                                            'sample', sample,
                                            'documentation_date', documentation_date,
                                            'morphology_value', morphology_value,
                                            'morphology_type', morphology_type,
                                            'tumor_content', tumor_content,
                                            'grading', grading,
                                            'documentation_date', documentation_date,
                                            'entry_date', entry_date
                                        )) AS morphology FROM  kc.morphology) AS m ON p.pid = m.pid
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls (jsonb_build_object(
                                            'id', id,
                                            'pid', pid,
                                            'sample', sample,
                                            'lesion', lesion,
                                            'lesion_type', lesion_type,
                                            'documentation_date', documentation_date,
                                            'entry_date', entry_date
                                        )) AS lesion FROM kc.lesion) AS l ON p.pid = l.pid
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls (jsonb_build_object(
                                            'id', id,
                                            'pid', pid,
                                            'sample', sample,
                                            'therapy', therapy,
                                            'cycles', cycles,
                                            'response', response,
                                            'best_response', best_response,
                                            'therapy_start', therapy_start,
                                            'therapy_end', therapy_end,
                                            'best_response_start', best_response_start,
                                            'best_response_end', best_response_end,
                                                'entry_date', entry_date
                                        )) AS therapy FROM kc.therapy) AS t ON p.pid = t.pid
                                             LEFT JOIN (SELECT pid,     jsonb_strip_nulls (jsonb_build_object(
                                            'id', id,
                                            'pid', pid,
                                            'sample', sample,
                                            'type', type,
                                            'value', "value",
                                            'documentation_date', documentation_date,
                                            'entry_date', entry_date
                                        )) AS clinical_parameter FROM kc.clinical_parameter) AS cp ON p.pid = cp.pid
                                             LEFT JOIN (SELECT pid, mtb_state,    jsonb_strip_nulls (jsonb_build_object(
                                            'tumorboard_id', mtb_id,
                                            'date', mtb_date,
                                            'state', mtb_state
                                        )) AS mtb FROM mtb.patients_with_mtbs) AS mtb ON p.pid = mtb.pid
                                             LEFT JOIN (SELECT pid, finished AS patient_finished FROM kc.presentations)
                                        AS presentation ON p.pid = presentation.pid
                                    GROUP BY p.pid, birthdate,gender, state, site, p.applicant,
                                             (CASE WHEN(state='Load')THEN true ELSE false END)
                                        );

DROP  VIEW IF EXISTS kc.trials_with_recommendations CASCADE;
CREATE  VIEW kc.trials_with_recommendations AS
(
SELECT DISTINCT
    recommendation_data_id,
    tdir.trial_id AS trial_id,
    nct_id,
    trial,
    url,
    description,
    availability,
    "user",
    td.timestamp AS date
FROM kc.trial_data_in_recommendation AS tdir
         LEFT JOIN kc_wdb.trial_data AS td ON tdir.trial_id = td.trial_id
ORDER BY recommendation_data_id
    );

DROP MATERIALIZED VIEW IF EXISTS kc.genes_in_samples CASCADE;
CREATE MATERIALIZED VIEW kc.genes_in_samples AS (
SELECT DISTINCT pid, gene, samples FROM kc.gene_summary
                                     );
CREATE INDEX IF NOT EXISTS genes_in_samples_pid_index ON kc.genes_in_samples (pid);
CREATE UNIQUE INDEX IF NOT EXISTS genes_in_samples_unique_index ON kc.genes_in_samples (pid, gene, samples);

DROP MATERIALIZED VIEW IF EXISTS kc.clinical_parameter_biomarker_no_exist;
CREATE MATERIALIZED VIEW kc.clinical_parameter_biomarker_no_exist AS (
                                                                     SELECT * FROM pool.clinical_parameter
                                                                              WHERE uuid_generate_v5(UUID_NS_OID(),'clinical_parameter' ||id||pid||coalesce(sample,'')) NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                                         );

DROP MATERIALIZED VIEW IF EXISTS kc.clinical_parameter_biomarker_exist;
CREATE MATERIALIZED VIEW kc.clinical_parameter_biomarker_exist AS (
                                                                  SELECT * FROM pool.clinical_parameter
                                                                           WHERE uuid_generate_v5(UUID_NS_OID(),'clinical_parameter' ||id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                                     );

DROP MATERIALIZED VIEW IF EXISTS kc.diagnosis_biomarker_no_exist;
CREATE MATERIALIZED VIEW kc.diagnosis_biomarker_no_exist AS (
                                                            SELECT * FROM pool.diagnosis WHERE uuid_generate_v5(UUID_NS_OID(),'diagnosis' || id||pid||coalesce(sample,'')) NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                                );

DROP MATERIALIZED VIEW IF EXISTS kc.diagnosis_biomarker_exist;
CREATE MATERIALIZED VIEW kc.diagnosis_biomarker_exist AS (
                                                         SELECT * FROM pool.diagnosis WHERE uuid_generate_v5(UUID_NS_OID(),'diagnosis' || id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                             );

DROP MATERIALIZED VIEW IF EXISTS kc.morphology_biomarker_no_exist;
CREATE MATERIALIZED VIEW kc.morphology_biomarker_no_exist AS (
SELECT * FROM pool.morphology WHERE uuid_generate_v5(UUID_NS_OID(),'morphology' ||id||pid||coalesce(sample,''))
                                        NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                                 );

DROP MATERIALIZED VIEW IF EXISTS kc.morphology_biomarker_exist;
CREATE MATERIALIZED VIEW kc.morphology_biomarker_exist AS (
                                                          SELECT * FROM pool.morphology WHERE uuid_generate_v5(UUID_NS_OID(),'morphology' ||id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                              );
DROP  VIEW IF EXISTS kc.group_types cascade;
CREATE VIEW kc.group_types AS (
                                      SELECT DISTINCT * FROM kc_wdb.group_types
                                          );


-- Aggregate to accumulate arrays -
DROP AGGREGATE IF EXISTS array_accum_state(pool.state[]) CASCADE;
CREATE AGGREGATE array_accum_state (pool.state[]) (
    sfunc = array_cat,
    stype = pool.state[],
    initcond = '{}'
    );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typing_aggregated CASCADE;
CREATE MATERIALIZED VIEW kc.hla_typing_aggregated AS
(
SELECT a1.pid                                                                              as pid,
             a1.sample                                                                           AS sample,
             uuid_generate_v5(UUID_NS_OID(), array_to_string(array_agg(DISTINCT id), ';'))                      AS id,
             MAX(entry_date)                                                                     AS entry_date,
             MAX(documentation_date) AS documentation_date,
             CASE
                 WHEN (array_length(array_unique(array_accum_varchar(DISTINCT values)), 1) > 2) THEN true
                 ELSE false END                                                                  AS warning,
       array_accum_state(distinct state) as state,
             hla_locus,
             CASE
                 WHEN (array_length(array_agg(DISTINCT hla_sample_name), 1) =
                       array_length(array_accum_varchar(DISTINCT sample_names), 1))
                     THEN jsonb_strip_nulls(jsonb_build_object('warning',
                                                               CASE WHEN (array_length(array_unique(array_accum_varchar(DISTINCT values)), 1) > 2) THEN true END,
                                                               'hla_samples', jsonb_object_agg(hla_sample_name,hla_typing_value),
                                                               'id', uuid_generate_v5(UUID_NS_OID(), array_to_string(array_agg(DISTINCT id), ';')),
                                                               'pid',a1.pid,
                                                               'sample', a1.sample,
                                                               'documentation_date',MAX(documentation_date),
                                                               'entry_date',  MAX(entry_date)))
                 ELSE  jsonb_strip_nulls(jsonb_build_object('warning',
                                                            CASE WHEN (array_length(array_unique(array_accum_varchar(DISTINCT values)), 1) > 2) THEN true END,
                                                            'hla_samples',
                                                            jsonb_object_agg(hla_sample_name,hla_typing_value) ||
                                                            hla_typing_na(
                                                                    array_diff(
                                                                            array_sort(array_agg(DISTINCT hla_sample_name)),
                                                                            array_sort(array_accum_varchar(DISTINCT sample_names)))),
                                                            'id', uuid_generate_v5(UUID_NS_OID(), array_to_string(array_agg(DISTINCT id), ';')),
                                                            'pid',a1.pid,
                                                            'samples', a1.sample,
                                                            'documentation_date',MAX(documentation_date),
                                                            'entry_date',  MAX(entry_date)))
                 END                                                                             AS hla_typing,
       CASE WHEN 'deprecated'::pool.state = ANY (array_accum_state(distinct state)) THEN true  ELSE false END    AS deprecated
      FROM (SELECT pid,
                   sample,
                   hla_locus,
                   hla_sample_name,
                   array_agg(DISTINCT hla_sample_value)                                          AS values,
                   uuid_generate_v5(UUID_NS_OID(),
                                    array_to_string(array_agg(DISTINCT id), ';'))                AS id,
                   CASE
                       WHEN (array_length(array_agg(hla_sample_value), 1) = 2)
                           THEN array_agg(hla_sample_value)
                       WHEN (array_length(array_agg(hla_sample_value), 1) = 1)
                           THEN  array_agg(hla_sample_value) || array_agg(hla_sample_value)
                       END                                                                       AS hla_typing_value,
                   array_agg(distinct state)                                                     AS state,
                   MAX(documentation_date)                                                       AS documentation_date,
                   MAX(entry_date)                                                               AS entry_date
            FROM pool.hla_typing
            GROUP BY pid, sample, hla_locus, hla_sample_name
           ) AS a1
               LEFT JOIN (SELECT sample, array_agg(DISTINCT hla_sample_name) AS sample_names
                          FROM kc.hla_typing
                          GROUP BY pid, sample) AS sample_overview
                         ON a1.sample = sample_overview.sample
      GROUP BY a1.pid, a1.sample, hla_locus
    );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typings_aggregated CASCADE;
CREATE MATERIALIZED VIEW kc.hla_typings_aggregated AS
(
SELECT
a2.pid                                                                               as pid,
             a2.sample                                                                           AS sample,
             uuid_generate_v5(UUID_NS_OID(), array_to_string(array_agg(DISTINCT id), ';'))                      AS id,
       MAX(entry_date)                                                                     AS entry_date,
       CASE WHEN (true =ANY(array_agg(warning))) THEN true ELSE false END  AS warning,
       CASE WHEN 'deprecated'::pool.state = ANY (array_accum_state(distinct state)) THEN true  ELSE false END    AS deprecated,
    jsonb_strip_nulls(jsonb_build_object(
    'hla_typing', jsonb_object_agg(hla_locus,hla_typing),
        'id', uuid_generate_v5(UUID_NS_OID(), array_to_string(array_agg(DISTINCT id), ';')),
    'pid',a2.pid,
        'sample', a2.sample,
        'documentation_date',MAX(documentation_date),
        'entry_date',  MAX(entry_date)
    )) AS data
    FROM kc.hla_typing_aggregated AS a2
    GROUP BY a2.pid, a2.sample
    );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typing_no_exist;
CREATE MATERIALIZED VIEW kc.hla_typing_no_exist AS (
                                                             SELECT * FROM kc.hla_typing_aggregated
  WHERE uuid_generate_v5(UUID_NS_OID(),'hla_typing'|| id||pid||coalesce(sample,'')) NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                                 );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typing_exist;
CREATE MATERIALIZED VIEW kc.hla_typing_exist AS (
                                                          SELECT * FROM kc.hla_typing_aggregated
    WHERE uuid_generate_v5(UUID_NS_OID(),'hla_typing'|| id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                              );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typings_no_exist;
CREATE MATERIALIZED VIEW kc.hla_typings_no_exist AS (
                                                   SELECT * FROM kc.hla_typings_aggregated
                                                   WHERE uuid_generate_v5(UUID_NS_OID(),'hla_typings'|| id||pid||coalesce(sample,'')) NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                       );

DROP MATERIALIZED VIEW IF EXISTS kc.hla_typings_exist;
CREATE MATERIALIZED VIEW kc.hla_typings_exist AS (
                                                SELECT * FROM kc.hla_typings_aggregated
                                                WHERE uuid_generate_v5(UUID_NS_OID(),'hla_typings'|| id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                    );

DROP VIEW IF EXISTS kc.drugs_in_recommendations;
CREATE VIEW kc.drugs_in_recommendations AS (
SELECT pid, drug_expression FROM kc.recommendation_data
                                           );

DROP MATERIALIZED VIEW IF EXISTS kc.pharmacogenomic_biomarker CASCADE;
CREATE MATERIALIZED VIEW kc.pharmacogenomic_biomarker AS
(
SELECT id, pid,  sample, biomarker,gene, documentation_date, entry_date,
       jsonb_strip_nulls(jsonb_build_object(
               'id', id,
               'pid', pid,
               'sample', sample,
           'gene', gene,
                                 'harmonized_genotype',harmonized_genotype,
           'harmonized_phenotype',harmonized_phenotype,
           'pharmacogenomic_sample',pharmacogenomic_sample,
                                 'stargazer_genotype',stargazer_genotype,
                                  'stargazer_curated_genotype', stargazer_curated_genotype,
                                 'stargazer_genotype_tags', stargazer_genotype_tags,
           'aldy_genotype',aldy_genotype,
           'aldy_curated_genotype',aldy_curated_genotype,
                                 'aldy_genotype_tags',aldy_genotype_tags,
                                 'pypgx_genotype',pypgx_genotype,
           'pypgx_curated_genotype',pypgx_curated_genotype,
           'pypgx_genotype_tags',pypgx_genotype_tags,
                                 'cyrius_genotype',cyrius_genotype,
           'cyrius_curated_genotype',cyrius_curated_genotype,
           'cyrius_genotype_tags',cyrius_genotype_tags,
                                 'stargazer_phenotype',stargazer_phenotype,
           'pypgx_phenotype',pypgx_phenotype,
           'stargazer_dip_sv',stargazer_dip_sv,
                                 'pypgx_cnv',pypgx_cnv,
           'harmonization_comment',harmonization_comment,
           'harm_allele1',harm_allele1,
           'harm_allele2',harm_allele2,
                                 'recommendations', jsonb_agg( DISTINCT recommendation) FILTER (WHERE recommendation IS NOT NULL)
                             )) AS data,
   CASE WHEN('deprecated'  =ANY(array_agg(DISTINCT state))) THEN 'deprecated'
   WHEN('changed' =ANY(array_agg(DISTINCT state))) THEN 'changed'
   ELSE 'new' END AS state
FROM (
    SELECT result.id AS id, result.pid AS pid, result.sample AS sample, result.gene || ' (' || result.harmonized_genotype || ';' || result.harmonized_phenotype || ')' AS biomarker,result.gene AS gene,
           result.harmonized_genotype AS harmonized_genotype, result.harmonized_phenotype  AS harmonized_phenotype,
        result.pharmacogenomic_sample AS pharmacogenomic_sample,stargazer_genotype, stargazer_curated_genotype, stargazer_genotype_tags,  aldy_genotype, aldy_curated_genotype, aldy_genotype_tags,
           pypgx_genotype, pypgx_curated_genotype,  pypgx_genotype_tags, cyrius_genotype, cyrius_curated_genotype, cyrius_genotype_tags,  stargazer_phenotype, pypgx_phenotype, stargazer_dip_sv,
           pypgx_cnv,  harmonization_comment,  harm_allele1,  harm_allele2, result.documentation_date as documentation_date, result.entry_date AS entry_date,
         CASE WHEN(drug IS NOT NULL) THEN  jsonb_strip_nulls(jsonb_build_object('drug',drug,'recommendation',recommendation, 'knowledgebase', knowledgebase)) END AS recommendation,
           result.state AS state
    FROM pool.pharmacogenomic_result AS result
        LEFT JOIN pool.pharmacogenomic_recommendation AS rec ON result.pid = rec.pid AND
        result.sample = rec.sample AND
result.gene = rec.gene AND
result.harmonized_genotype = rec.harmonized_genotype AND
result.harmonized_phenotype = rec.harmonized_phenotype AND
result.pharmacogenomic_sample = rec.pharmacogenomic_sample
              ) AS a
              GROUP BY id, pid,  sample, biomarker, gene, harmonized_genotype, harmonized_phenotype, pharmacogenomic_sample,stargazer_genotype, stargazer_curated_genotype, stargazer_genotype_tags,  aldy_genotype, aldy_curated_genotype, aldy_genotype_tags,
           pypgx_genotype, pypgx_curated_genotype,  pypgx_genotype_tags, cyrius_genotype, cyrius_curated_genotype, cyrius_genotype_tags,  stargazer_phenotype, pypgx_phenotype, stargazer_dip_sv,
           pypgx_cnv,  harmonization_comment,  harm_allele1,  harm_allele2, documentation_date, entry_date
);

DROP MATERIALIZED VIEW IF EXISTS kc.pharmacogenomic_biomarker_no_exist;
CREATE MATERIALIZED VIEW kc.pharmacogenomic_biomarker_no_exist AS (
SELECT * FROM kc.pharmacogenomic_biomarker WHERE uuid_generate_v5(UUID_NS_OID(),'pharmacogenomic' ||id||pid||coalesce(sample,'')) NOT IN (SELECT biomarker_id FROM kc.biomarker)
                                                                 );

DROP MATERIALIZED VIEW IF EXISTS kc.pharmacogenomic_biomarker_exist;
CREATE MATERIALIZED VIEW kc.pharmacogenomic_biomarker_exist AS (
 SELECT * FROM kc.pharmacogenomic_biomarker WHERE uuid_generate_v5(UUID_NS_OID(),'pharmacogenomic' ||id||pid||coalesce(sample,'')) IN (SELECT biomarker_id FROM kc.biomarker)
                                                              );

create table IF NOT EXISTS kc.bmso_mapping
(
    kc_variant_type varchar not null
        constraint sequence_ontology_mapping_pk
            primary key,
    bmso_accession  varchar not null
);

create table IF NOT EXISTS kc.trial_query
(
    id        uuid                                   not null
        constraint trial_query_pk
            primary key,
    query     jsonb                                  not null,
    timestamp timestamp with time zone default now() not null
);

create table IF NOT EXISTS kc.trial_query_metadata
(
    query_id       uuid                                   not null
        constraint trial_query_metadata_pk
            primary key
        constraint trial_query_metadata_trial_query_id_fk
            references kc.trial_query,
    pid            varchar                                not null,
    sample         varchar,
    type           varchar                                not null,
    knowledge_base varchar                                not null,
    response       jsonb,
    processed      boolean                  default false not null,
    timestamp      timestamp with time zone default now() not null
);

create table IF NOT EXISTS kc.trial_selection
(
    query_id           uuid                                   not null
        constraint trial_selection___fk
            references kc.trial_query_metadata,
    registry_id        varchar                                not null,
    trial_arm          varchar                                not null,
    inclusion_criteria jsonb                                  not null,
    exclusion_criteria jsonb                                  not null,
    timestamp          timestamp with time zone default now() not null,
    constraint trial_selection_pk
        primary key (query_id, registry_id, trial_arm)
);

create table IF NOT EXISTS kc.icdo3_to_oncotree
(
    code_icdo3morph varchar,
    code_icdo3topo  varchar,
    code_oncotree   varchar,
    timestamp       timestamp with time zone default now() not null,
    knowledge_base  varchar                  default 'TMO-POT'::character varying,
    preferred       boolean                  default false,
    curated         boolean                  default false
);

create index if not exists icdo3_to_oncotree_code_icdo3morph_index
    on kc.icdo3_to_oncotree (code_icdo3morph);

create index if not exists icdo3_to_oncotree_code_icdo3topo_index
    on kc.icdo3_to_oncotree (code_icdo3topo);

create index if not exists icdo3_to_oncotree_code_oncotree_index
    on kc.icdo3_to_oncotree (code_oncotree);

DROP VIEW IF EXISTS kc.sync_state;
CREATE VIEW kc.sync_state AS (
                             SELECT REPLACE(SPLIT_PART(start.text,' (',2),')','') AS start_id,
                                    REPLACE(SPLIT_PART(finished.text,' (',2),')','') AS finished_id,
                                    SPLIT_PART(start.text,' (',1) AS start_text,
                                    SPLIT_PART(finished.text,' (',1) AS finished_text,
                                    start.timestamp AS start_date,
                                    finished.timestamp AS finished_date
                             FROM (SELECT * FROM kc.kc_log  where text ILIKE 'Start Update KC Data%') AS  start
                                      LEFT JOIN
                                  (SELECT * FROM kc.kc_log where text ILIKE 'Finished update KC Database%') AS finished
                                  ON REPLACE(SPLIT_PART(start.text,' (',2),')','') = REPLACE(SPLIT_PART(finished.text,' (',2),')','')
                             ORDER BY start_date DESC
                                 LIMIT 1)
;