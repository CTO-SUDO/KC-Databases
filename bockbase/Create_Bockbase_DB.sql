SELECT 'CREATE DATABASE bockbase' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'bockbase')\gexec

\c bockbase

CREATE SCHEMA IF NOT EXISTS recommendations;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
ALTER EXTENSION "uuid-ossp" SET SCHEMA recommendations;

CREATE TABLE IF NOT EXISTS recommendations.bockbase_log(
                                                           text varchar,
                                                           exception varchar,
                                                           timestamp timestamp DEFAULT current_timestamp
);

create table IF NOT EXISTS recommendations.trial_data
(
    trial_id     uuid                                not null
        constraint trial_data_pkey
            primary key,
    nct_id       varchar,
    trial        varchar                             not null,
    url          varchar,
    availability varchar,
    "user"       varchar                             not null,
    timestamp    timestamp default CURRENT_TIMESTAMP not null,
    description  varchar                             not null
);

create table IF NOT EXISTS recommendations.evidence_level_ranking
(
    score               numeric not null,
    evidence_level_source       varchar not null,
    evidence_level      varchar not null,
    evidence_level_text varchar,
    constraint evidence_level_ranking_pkey
        primary key (evidence_level_source, evidence_level)
);

-- Reference --
CREATE TABLE recommendations."reference" (
                                             id uuid not null,
                                             reference  varchar not null,
                                             knowledgebase  varchar,
                                             source varchar,
                                             title varchar,
                                             authors varchar,
                                             journal varchar,
                                             url varchar,
                                             publication_date varchar,
                                             timestamp timestamp not null default CURRENT_TIMESTAMP,
                                             PRIMARY KEY(id),
                                             UNIQUE (id)
);

-- Effect --
CREATE TABLE recommendations."effect" (
                                          effect  varchar not null,
                                          type  varchar not null,
                                          timestamp timestamp not null default CURRENT_TIMESTAMP,
                                          PRIMARY KEY(effect,type),
                                          UNIQUE (effect, type)
);
CREATE INDEX IF NOT EXISTS effect_effect_index ON recommendations.effect (effect);
CREATE INDEX IF NOT EXISTS effect_type_index ON recommendations.effect (type);
CLUSTER recommendations.effect USING effect_type_index;

-- Gene --
CREATE TABLE recommendations."gene" (
                                        gene varchar not null,
                                        timestamp timestamp not null default CURRENT_TIMESTAMP,
                                        PRIMARY KEY(gene),
                                        UNIQUE (gene)
);

CREATE TABLE recommendations."gene_ids" (
                                            gene varchar not null,
                                            type varchar,
                                            id varchar,
                                            timestamp timestamp not null default CURRENT_TIMESTAMP,
                                            FOREIGN KEY (gene) REFERENCES recommendations."gene" (gene) on delete cascade,
                                            PRIMARY KEY(gene,type,id),
                                            UNIQUE (gene,type,id)
);
CREATE INDEX IF NOT EXISTS gene_ids_gene ON recommendations.gene_ids (gene);

-- Transcripts --
CREATE TABLE recommendations."transcripts" (
                                               transcript varchar not null,
                                               tsl integer,
                                               bp_length integer,
                                               knowledgebase varchar,
                                               gene varchar not null,
                                               version integer,
                                               biotype varchar,
                                               timestamp timestamp not null default CURRENT_TIMESTAMP,
                                               FOREIGN KEY (gene) REFERENCES recommendations."gene" (gene) on delete cascade,
                                               PRIMARY KEY(transcript),
                                               UNIQUE (transcript)
);
CREATE INDEX IF NOT EXISTS transcripts_gene_index  ON recommendations.transcripts (gene);
CREATE INDEX IF NOT EXISTS transcripts_tsl_index ON recommendations.transcripts (tsl);
CREATE INDEX IF NOT EXISTS transcripts_bp_length_index ON recommendations.transcripts (bp_length);
CLUSTER recommendations.transcripts USING transcripts_gene_index;

-- Drug --
CREATE TABLE recommendations."drug" (
                                        drug  varchar not null,
                                        type  varchar not null,
                                        PRIMARY KEY(drug, type),
                                        UNIQUE (drug, type),
                                        timestamp timestamp not null default CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS drug_drug_index  ON recommendations.drug (drug);
CREATE INDEX IF NOT EXISTS drug_type_index  ON recommendations.drug (type);
CLUSTER recommendations.drug USING drug_type_index;

-- Pathway --
CREATE TABLE recommendations."pathway" (
                                           pathway varchar not null,
                                           timestamp timestamp not null default CURRENT_TIMESTAMP,
                                           PRIMARY KEY(pathway),
                                           UNIQUE (pathway)
);

create  or replace function recommendations.get_newestpathwaylfd_no()
    returns integer
    language plpgsql
as
$$
declare
    result integer;
begin
    SELECT COALESCE(MAX(origin_id_readable),1) +1 INTO result FROM recommendations."pathway_description";
    return result;
end;
$$;

-- Pathway Description --
CREATE TABLE recommendations."pathway_description" (
                                                       id uuid not null,
                                                       origin_id uuid not null,
                                                       parent_id uuid,
                                                       origin_id_readable integer not null DEFAULT recommendations.get_newestpathwaylfd_no(),
                                                       description varchar not null,
                                                       pathway varchar not null,
                                                       url varchar,
                                                       comment varchar,
                                                       gene varchar not null,
                                                       knowledgebase varchar,
                                                       tags varchar[],
                                                       state varchar not null,
                                                       "user" varchar not null,
                                                       "source" varchar,
                                                       "timestamp" timestamp not null default CURRENT_TIMESTAMP,
                                                       "creator" varchar,
                                                       "creation_date" timestamp,
                                                       "review_date" timestamp,
                                                       "revision_flag" boolean default false,
                                                       PRIMARY KEY(id),
                                                       UNIQUE (id),
                                                       FOREIGN KEY (pathway) REFERENCES recommendations."pathway" (pathway) on delete cascade,
                                                       FOREIGN KEY (gene) REFERENCES recommendations."gene" (gene) on delete cascade
);
CREATE INDEX IF NOT EXISTS pathway_description_pathway_index ON recommendations.pathway_description (pathway);
CREATE INDEX IF NOT EXISTS pathway_description_gene_index ON recommendations.pathway_description (gene);
CLUSTER recommendations.pathway_description USING pathway_description_gene_index;

DROP VIEW IF EXISTS recommendations."pathway_description_newest";
CREATE VIEW recommendations."pathway_description_newest" AS (
                                                            SELECT  distinct on(origin_id)
                                                                CASE WHEN (id = origin_id) THEN true ELSE false END AS origin,
                                                                id, origin_id,  parent_id, origin_id_readable, description,pathway,  url, comment,
                                                                gene, knowledgebase, state,  "user", "source",  "timestamp",
                                                                "creator" ,"creation_date" , "review_date" , "revision_flag"
                                                            FROM recommendations."pathway_description"
                                                            ORDER BY origin_id, "timestamp" DESC
                                                                );

create  or replace function recommendations.get_newestdescriptionlfd_no()
    returns integer
    language plpgsql
as
$$
declare
    result integer;
begin
    SELECT COALESCE(MAX(origin_id_readable),1) +1 INTO result FROM recommendations."biomarker_description";
    return result;
end;
$$;

-- Biomarker Description --
CREATE TABLE recommendations."biomarker_description" (
                                                         id uuid not null,
                                                         origin_id uuid not null,
                                                         parent_id uuid,
                                                         origin_id_readable integer not null DEFAULT recommendations.get_newestdescriptionlfd_no(),
                                                         description  varchar not null,
                                                         knowledgebase varchar,
                                                         biomarker varchar not null,
                                                         biomarker_type varchar,
                                                         state varchar not null,
                                                         evidence_level  varchar,
                                                         evidence_level_source varchar,
                                                         "user" varchar not null,
                                                         "source" varchar,
                                                         comment varchar,
                                                         type varchar not null,
                                                         tags varchar[] not null,
                                                         timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                         "creator" varchar,
                                                         "creation_date" timestamp,
                                                         "review_date" timestamp,
                                                         "revision_flag" boolean default false,
                                                         PRIMARY KEY(id),
                                                         UNIQUE (id)
);
CREATE INDEX IF NOT EXISTS biomarker_description_biomarker_index  ON recommendations.biomarker_description (biomarker);
CLUSTER recommendations.biomarker_description USING biomarker_description_biomarker_index;

DROP VIEW IF EXISTS recommendations."biomarker_description_newest";
CREATE VIEW recommendations."biomarker_description_newest" AS (
                                                              SELECT  distinct on(origin_id)
                                                                  CASE WHEN (id = origin_id) THEN true ELSE false END AS origin,
                                                                  id,origin_id,parent_id,origin_id_readable,description,bd.knowledgebase,biomarker,state,elr.evidence_level,"user",source,comment,type,tags,timestamp,biomarker_type,
                                                                  score AS    level_of_evidence_score,evidence_level_text AS level_of_evidence_text,elr.evidence_level_source,
                                                                  "creator" ,"creation_date" , "review_date" , "revision_flag"
                                                              FROM recommendations."biomarker_description" AS bd
                                                                       LEFT JOIN recommendations.evidence_level_ranking AS elr ON bd.evidence_level = elr.evidence_level AND bd.evidence_level_source = elr.evidence_level_source
                                                              ORDER BY origin_id, "timestamp" DESC
                                                                  );

-- Reference for Biomarker Information--
create table recommendations.reference_for_biomarker_description
(
    reference_id             uuid                                not null,
    timestamp                timestamp default CURRENT_TIMESTAMP not null,
    evidence_level  varchar,
    evidence_level_source  varchar,
    comment                  varchar,
    state                    varchar,
    "user"                   varchar,
    biomarker_description_id uuid                                not null,
    biomarker_description_origin_id uuid                                ,
    constraint reference_for_gene_description_pk  primary key (biomarker_description_id, reference_id),
    FOREIGN KEY (reference_id) references recommendations."reference" (id)  on delete cascade,
    FOREIGN KEY (biomarker_description_id) REFERENCES recommendations.biomarker_description (id) on delete cascade,
    UNIQUE (biomarker_description_id, reference_id)
);
CREATE INDEX IF NOT EXISTS reference_for_biomarker_description_biomarker_description_index ON recommendations.reference_for_biomarker_description (biomarker_description_id);
CREATE INDEX IF NOT EXISTS reference_for_biomarker_description_reference_index ON recommendations.reference_for_biomarker_description (reference_id);

DROP VIEW IF EXISTS recommendations.full_biomarker_description_references;
CREATE VIEW recommendations.full_biomarker_description_references AS (
                                                                     SELECT
                                                                         reference_id,
                                                                         biomarker_description_id,
                                                                         reference,
                                                                         r.knowledgebase,
                                                                         source,
                                                                         title,
                                                                         authors,
                                                                         journal,
                                                                         url,
                                                                         publication_date,
                                                                         rbd.timestamp,
                                                                         rbd.evidence_level,
                                                                         score AS    level_of_evidence_score, evidence_level_text AS level_of_evidence_text,
                                                                         elr.evidence_level_source,
                                                                         comment,
                                                                         state,
                                                                         "user"
                                                                     FROM recommendations.reference_for_biomarker_description AS rbd
                                                                              INNER JOIN recommendations.reference AS r ON rbd.reference_id = r.id
                                                                              LEFT JOIN recommendations.evidence_level_ranking AS elr ON rbd.evidence_level = elr.evidence_level AND  rbd.evidence_level_source = elr.evidence_level_source
                                                                         );


create  or replace function recommendations.get_newestbealfd_no()
    returns integer
    language plpgsql
as
$$
declare
    result integer;
begin
    SELECT COALESCE(MAX(origin_id_readable),1) +1 INTO result FROM recommendations."effect_information";
    return result;
end;
$$;

-- Effect information --
CREATE TABLE recommendations."effect_information" (
                                                      id uuid not null,
                                                      origin_id uuid not null,
                                                      parent_id uuid,
                                                      origin_id_readable integer not null DEFAULT recommendations.get_newestbealfd_no(),
                                                      biomarker  varchar not null,
                                                      biomarker_type  varchar,
                                                      fusion  varchar,
                                                      tags varchar[] not null,
                                                      alteration varchar,
                                                      target_pos_neg boolean,
                                                      alteration_pos_neg boolean,
                                                      evidence_level  varchar,
                                                      evidence_level_source varchar,
                                                      effect varchar not null,
                                                      type  varchar not null,
                                                      state varchar not null,
                                                      "user" varchar not null,
                                                      "source" varchar,
                                                      "knowledgebase" varchar not null,
                                                      comment varchar,
                                                      timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                      "creator" varchar,
                                                      "creation_date" timestamp,
                                                      "review_date" timestamp,
                                                      "revision_flag" boolean default false,
                                                      FOREIGN KEY (effect, type) REFERENCES recommendations."effect" (effect, type) on delete cascade,
                                                      PRIMARY KEY(id),
                                                      UNIQUE (id)
);
CREATE INDEX IF NOT EXISTS effect_information_biomarker_index ON recommendations.effect_information (biomarker);
CREATE INDEX IF NOT EXISTS effect_information_effect_index  ON recommendations.effect_information (effect,type);

DROP VIEW IF EXISTS recommendations."effect_information_newest";
CREATE VIEW recommendations."effect_information_newest" AS (
                                                           SELECT  distinct on(origin_id)
                                                               CASE WHEN (id = origin_id) THEN true ELSE false END AS origin,
                                                               id, origin_id, parent_id, origin_id_readable, biomarker, fusion, tags, alteration, target_pos_neg, alteration_pos_neg, biomarker_type,
                                                               ei.evidence_level, effect, type, state, "user", source, ei.knowledgebase, comment, timestamp,
                                                               score AS    level_of_evidence_score, evidence_level_text AS level_of_evidence_text, elr.evidence_level_source,
                                                               "creator" ,"creation_date" , "review_date" , "revision_flag"
                                                           FROM recommendations."effect_information" AS ei
                                                                    LEFT JOIN recommendations.evidence_level_ranking AS elr ON ei.evidence_level = elr.evidence_level AND ei.evidence_level_source = elr.evidence_level_source
                                                           ORDER BY origin_id, "timestamp" DESC
                                                               );

-- Reference for Effect --
CREATE TABLE recommendations."reference_for_effect_information" (
                                                                    effect_information_id  uuid not null,
                                                                    effect_information_origin_id  uuid,
                                                                    reference_id  uuid not null,
                                                                    timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                                    evidence_level  varchar,
                                                                    evidence_level_source varchar,
                                                                    comment                  varchar,
                                                                    state                    varchar,
                                                                    "user"                   varchar,
                                                                    FOREIGN KEY (reference_id) REFERENCES recommendations."reference" (id) on delete cascade,
                                                                    FOREIGN KEY (effect_information_id) REFERENCES recommendations."effect_information" (id) on delete cascade,
                                                                    PRIMARY KEY(effect_information_id, reference_id),
                                                                    UNIQUE (effect_information_id, reference_id)
);
CREATE INDEX IF NOT EXISTS reference_for_effect_information_reference_index ON recommendations.reference_for_effect_information (reference_id);
CREATE INDEX IF NOT EXISTS effect_information_effect_information_index ON recommendations.reference_for_effect_information (effect_information_id);

DROP VIEW IF EXISTS recommendations.full_effect_information_references;
CREATE VIEW recommendations.full_effect_information_references AS (
                                                                  SELECT
                                                                      reference_id,
                                                                      effect_information_id,
                                                                      reference,
                                                                      r.knowledgebase,
                                                                      source,
                                                                      title,
                                                                      authors,
                                                                      journal,
                                                                      url,
                                                                      publication_date,
                                                                      rei.timestamp,
                                                                      elr.evidence_level,
                                                                      score AS    level_of_evidence_score, evidence_level_text AS level_of_evidence_text, elr.evidence_level_source,
                                                                      comment,
                                                                      state,
                                                                      "user"
                                                                  FROM recommendations.reference_for_effect_information AS rei
                                                                           INNER JOIN recommendations.reference AS r ON rei.reference_id = r.id
                                                                           LEFT JOIN recommendations.evidence_level_ranking AS elr ON rei.evidence_level = elr.evidence_level AND  rei.evidence_level_source = elr.evidence_level_source
                                                                      );

create  or replace function recommendations.get_newestdruglfd_no()
    returns integer
    language plpgsql
as
$$
declare
    result integer;
begin
    SELECT COALESCE(MAX(origin_id_readable),1) +1 INTO result FROM recommendations."drug_information";
    return result;
end;
$$;

-- Drug Information --
CREATE TABLE recommendations."drug_information" (
                                                    id uuid not null,
                                                    origin_id uuid not null,
                                                    parent_id uuid,
                                                    origin_id_readable integer not null DEFAULT recommendations.get_newestdruglfd_no(),
                                                    biomarker  varchar not null,
                                                    biomarker_type  varchar,
                                                    fusion  varchar,
                                                    tags varchar[] not null,
                                                    alteration varchar,
                                                    entity  varchar,
                                                    target_pos_neg boolean,
                                                    alteration_pos_neg boolean,
                                                    entity_pos_neg boolean,
                                                    drug  varchar,
                                                    drug_expression json,
                                                    effect_of_drug  varchar,
                                                    evidence_level  varchar,
                                                    evidence_level_source varchar,
                                                    prescription_information  varchar,
                                                    evidence_text  varchar,
                                                    state varchar not null,
                                                    knowledgebase varchar not null,
                                                    "user" varchar not null,
                                                    "source" varchar,
                                                    comment varchar,
                                                    timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                    "creator" varchar,
                                                    "creation_date" timestamp,
                                                    "review_date" timestamp,
                                                    "revision_flag" boolean default false,
                                                    PRIMARY KEY(id),
                                                    UNIQUE (id)
);
CREATE INDEX IF NOT EXISTS drug_information_biomarker_index ON recommendations.drug_information (biomarker);

DROP VIEW IF EXISTS recommendations."drug_information_newest";
CREATE VIEW recommendations."drug_information_newest" AS (
                                                         SELECT  distinct on(origin_id)
                                                             CASE WHEN (id = origin_id) THEN true ELSE false END AS origin,
                                                             id,origin_id,parent_id,origin_id_readable, biomarker,fusion,tags,alteration,entity,target_pos_neg,alteration_pos_neg,entity_pos_neg, biomarker_type,
                                                             drug,drug_expression,effect_of_drug,di.evidence_level,prescription_information,evidence_text,state,di.knowledgebase,"user",source,comment,timestamp,
                                                             score AS    level_of_evidence_score, evidence_level_text AS level_of_evidence_text, elr.evidence_level_source AS evidence_level_source,
                                                             "creator" ,"creation_date" , "review_date" , "revision_flag"
                                                         FROM recommendations."drug_information" AS di
                                                                  LEFT JOIN recommendations.evidence_level_ranking AS elr ON di.evidence_level = elr.evidence_level
                                                             AND di.evidence_level_source = elr.evidence_level_source
                                                         ORDER BY origin_id, "timestamp" DESC
                                                             );

-- Reference for Drug Information --
CREATE TABLE recommendations."reference_for_drug_information" (
                                                                  drug_information_id uuid not null,
                                                                  drug_information_origin_id uuid,
                                                                  reference_id  uuid not null,
                                                                  timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                                  comment                  varchar,
                                                                  evidence_level  varchar,
                                                                  evidence_level_source varchar,
                                                                  state                    varchar,
                                                                  "user"                   varchar,
                                                                  FOREIGN KEY (reference_id) REFERENCES recommendations."reference" (id) on delete cascade,
                                                                  FOREIGN KEY (drug_information_id) REFERENCES recommendations."drug_information" (id) on delete cascade,
                                                                  PRIMARY KEY(reference_id,drug_information_id),
                                                                  UNIQUE (reference_id,drug_information_id)
);
CREATE INDEX IF NOT EXISTS reference_for_drug_information_drug_information_index ON recommendations.reference_for_drug_information (drug_information_id);
CREATE INDEX IF NOT EXISTS reference_for_drug_information_reference_index ON recommendations.reference_for_drug_information (reference_id);

DROP VIEW IF EXISTS recommendations.full_drug_information_references;
CREATE VIEW recommendations.full_drug_information_references AS (
                                                                SELECT
                                                                    reference_id,
                                                                    drug_information_id,
                                                                    reference,
                                                                    r.knowledgebase,
                                                                    source,
                                                                    title,
                                                                    authors,
                                                                    journal,
                                                                    url,
                                                                    publication_date,
                                                                    rei.timestamp,
                                                                    elr.evidence_level,
                                                                    score AS    level_of_evidence_score,
                                                                    evidence_level_text AS level_of_evidence_text,
                                                                    elr.evidence_level_source,
                                                                    comment,
                                                                    state,
                                                                    "user"
                                                                FROM recommendations.reference_for_drug_information AS rei
                                                                         INNER JOIN recommendations.reference AS r ON rei.reference_id = r.id
                                                                         LEFT JOIN recommendations.evidence_level_ranking AS elr ON rei.evidence_level = elr.evidence_level AND  rei.evidence_level_source = elr.evidence_level_source
                                                                    );

CREATE TABLE recommendations."important_genes" (
                                                   gene varchar not null,
                                                   type varchar not null,
                                                   PRIMARY KEY(gene,type),
                                                   UNIQUE (gene,type)
);
CREATE INDEX IF NOT EXISTS important_genes_gene_index ON recommendations.important_genes (gene);
CLUSTER recommendations.important_genes USING important_genes_gene_index;

DROP VIEW IF EXISTS recommendations.evidence_level_overview;
CREATE VIEW recommendations.evidence_level_overview AS (
                                                       SELECT DISTINCT biomarker, tag, (array_agg(ev ORDER BY ev ->> 'score' DESC
                                                           )
                                                           )[1
                                                           ] AS evidence_level
                                                       FROM
                                                           (
                                                               SELECT biomarker, t1 AS tag,
                                                                      jsonb_strip_nulls(jsonb_build_object(
                                                                              'evidence_level',di.evidence_level,
                                                                              'source', di.evidence_level_source,
                                                                              'text', evidence_level_text,
                                                                              'score', score
                                                                          )
                                                                          ) AS ev FROM recommendations.drug_information as di
                                                                                           left join recommendations.evidence_level_ranking AS elr on di.evidence_level = elr.evidence_level
                                                                                           CROSS JOIN LATERAL unnest(tags
                                                                   ) s (t1
                                                                   )
                                                               WHERE di.evidence_level IS NOT NULL
                                                               UNION (
                                                                   SELECT biomarker, t1 AS tag, jsonb_strip_nulls(jsonb_build_object(
                                                                           'evidence_level',ei.evidence_level,
                                                                           'source', ei.evidence_level_source,
                                                                           'text', evidence_level_text,
                                                                           'score', score
                                                                       )
                                                                       ) AS ev FROM recommendations.effect_information as ei
                                                                                        left join recommendations.evidence_level_ranking AS elr on ei.evidence_level = elr.evidence_level
                                                                                        CROSS JOIN LATERAL unnest(tags
                                                                       ) s (t1
                                                                       )
                                                                   WHERE ei.evidence_level IS NOT NULL
                                                               )
                                                           ) as f
                                                       GROUP BY biomarker, tag
                                                           );

DROP VIEW IF EXISTS recommendations.knowledgebases_overview;
CREATE VIEW recommendations.knowledgebases_overview AS
(
SELECT DISTINCT biomarker, tag, array_agg(knowledgebase) AS knowledgebases
FROM (SELECT biomarker,
             t1                       AS tag, knowledgebase
      FROM recommendations.drug_information as di
               CROSS JOIN LATERAL unnest(tags) s(t1)
      WHERE di.knowledgebase IS NOT NULL
      UNION
      (SELECT biomarker,
              t1                       AS tag, knowledgebase
       FROM recommendations.effect_information as ei
                CROSS JOIN LATERAL unnest(tags) s(t1)
       WHERE ei. knowledgebase IS NOT NULL)
      UNION
      (SELECT gene AS biomarker,
              t1  AS tag, knowledgebase
       FROM recommendations.pathway_description as pd
                CROSS JOIN LATERAL unnest(ARRAY['CNV','Fusion','Indel','Indel Germline','MNV','RNA','SNV','SNV Germline','SV','gSmVs'] ) s(t1)
       WHERE pd. knowledgebase IS NOT NULL)
      UNION
      (SELECT biomarker,
              t1                       AS tag, knowledgebase
       FROM recommendations.biomarker_description as bd
                CROSS JOIN LATERAL unnest(tags) s(t1)
       WHERE bd. knowledgebase IS NOT NULL)
     ) as f
GROUP BY biomarker, tag
    );

CREATE TABLE IF NOT EXISTS  recommendations.tag_types(
                                                         biomarker_tag varchar not null,
                                                         biomarker_type varchar not null,
                                                         UNIQUE (biomarker_tag,biomarker_type)
);

CREATE TABLE IF NOT EXISTS recommendations.group_types
(
    biomarker_group varchar(32) not null,
    biomarker_type varchar(32) not null,
    UNIQUE(biomarker_group,biomarker_type)
);

-- Pharmacogenomic --
create function recommendations.get_newestpharmacogenomiclfd_no() returns integer
    language plpgsql
as
$$
declare
    result integer;
begin
    SELECT COALESCE(MAX(origin_id_readable),1) +1 INTO result FROM recommendations."pharmacogenomic";
    return result;
end;
$$;

CREATE TABLE recommendations."pharmacogenomic" (
                                                   id uuid not null,
                                                   origin_id uuid not null,
                                                   parent_id uuid,
                                                   origin_id_readable integer not null DEFAULT recommendations.get_newestpharmacogenomiclfd_no(),

                                                   gene varchar not null,
                                                   drug  varchar not null,
                                                   drug_expression json,
                                                   harmonized_genotype varchar,
                                                   harmonized_phenotype varchar,
                                                   recommendation varchar,

                                                   evidence_level  varchar,
                                                   evidence_level_source varchar,

                                                   comment varchar,
                                                   knowledgebase varchar,
                                                   state varchar not null,
                                                   "user" varchar not null,
                                                   "source" varchar,
                                                   "timestamp" timestamp not null default CURRENT_TIMESTAMP,
                                                   "creator" varchar,
                                                   "creation_date" timestamp,
                                                   "review_date" timestamp,
                                                   "revision_flag" boolean default false,
                                                   PRIMARY KEY(id),
                                                   UNIQUE (id),
                                                   FOREIGN KEY (gene) REFERENCES recommendations."gene" (gene) on delete cascade
);
CREATE INDEX IF NOT EXISTS pathway_description_drug_index ON recommendations.pharmacogenomic (drug);
CREATE INDEX IF NOT EXISTS pharmacogenomic_gene_index ON recommendations.pharmacogenomic (gene,harmonized_genotype,harmonized_phenotype);
CLUSTER recommendations.pharmacogenomic USING pharmacogenomic_gene_index;

DROP VIEW IF EXISTS recommendations."pharmacogenomic_newest";
CREATE VIEW recommendations."pharmacogenomic_newest" AS (
                                                        SELECT  distinct on(origin_id)
                                                            CASE WHEN (id = origin_id) THEN true ELSE false END AS origin,
                                                            id,origin_id,parent_id,origin_id_readable,knowledgebase,state,"user",source,comment,timestamp,
                                                            "creator" ,"creation_date" , "review_date" , "revision_flag",
                                                            gene,drug, drug_expression, harmonized_genotype,harmonized_phenotype,recommendation,
                                                            bd.evidence_level, score AS    level_of_evidence_score, evidence_level_text AS level_of_evidence_text,
                                                            elr.evidence_level_source AS evidence_level_source
                                                        FROM recommendations."pharmacogenomic" AS bd
                                                                 LEFT JOIN recommendations.evidence_level_ranking AS elr ON bd.evidence_level = elr.evidence_level
                                                            AND bd.evidence_level_source = elr.evidence_level_source
                                                        ORDER BY origin_id, "timestamp" DESC
                                                            );

CREATE TABLE recommendations."reference_for_pharmacogenomic" (
                                                                 pharmacogenomic_id uuid not null,
                                                                 pharmacogenomic_origin_id uuid,
                                                                 reference_id  uuid not null,
                                                                 timestamp timestamp not null default CURRENT_TIMESTAMP,
                                                                 comment                  varchar,
                                                                 evidence_level  varchar,
                                                                 evidence_level_source varchar,
                                                                 state                    varchar,
                                                                 "user"                   varchar,
                                                                 FOREIGN KEY (reference_id) REFERENCES recommendations."reference" (id) on delete cascade,
                                                                 FOREIGN KEY (pharmacogenomic_id) REFERENCES recommendations."pharmacogenomic" (id) on delete cascade,
                                                                 PRIMARY KEY(reference_id,pharmacogenomic_id),
                                                                 UNIQUE (reference_id,pharmacogenomic_id)
);
CREATE INDEX IF NOT EXISTS reference_for_pharmacogenomic_index ON recommendations.reference_for_pharmacogenomic (pharmacogenomic_id);
CREATE INDEX IF NOT EXISTS reference_for_pharmacogenomic_reference_index ON recommendations.reference_for_pharmacogenomic (reference_id);

DROP VIEW IF EXISTS recommendations.full_pharmacogenomic_references;
CREATE VIEW recommendations.full_pharmacogenomic_references AS (
                                                               SELECT
                                                                   reference_id,
                                                                   pharmacogenomic_id,
                                                                   reference,
                                                                   r.knowledgebase,
                                                                   source,
                                                                   title,
                                                                   authors,
                                                                   journal,
                                                                   url,
                                                                   publication_date,
                                                                   rei.timestamp,
                                                                   elr.evidence_level,
                                                                   score AS    level_of_evidence_score,
                                                                   evidence_level_text AS level_of_evidence_text,
                                                                   elr.evidence_level_source,
                                                                   comment,
                                                                   state,
                                                                   "user"
                                                               FROM recommendations.reference_for_pharmacogenomic AS rei
                                                                        INNER JOIN recommendations.reference AS r ON rei.reference_id = r.id
                                                                        LEFT JOIN recommendations.evidence_level_ranking AS elr ON rei.evidence_level = elr.evidence_level AND  rei.evidence_level_source = elr.evidence_level_source
                                                                   );

-- Drugs --
create table IF NOT EXISTS recommendations.drug_catalog
(
    id                   varchar not null
        constraint drug_catalog_pk
            primary key,
    linked_id           varchar,
    status               varchar,
    name                 varchar,
    synonyms             varchar,
    usage                varchar,
    symbols_drug_target varchar,
    id_ncit            varchar,
    def_ncit           varchar,
    codes_atc            varchar,
    knowledgebase       varchar,
    timestamp            timestamp with time zone default now(),
    state                varchar not null
);

create table IF NOT EXISTS recommendations.drugclass_catalog
(
    id              varchar not null
        constraint drugclass_catalog_pk
            primary key,
    name            varchar,
    domain          varchar,
    basket          varchar,
    subbasket       varchar,
    target_family  varchar,
    chem_structure varchar,
    comment         varchar,
    knowledgebase  varchar,
    timestamp       timestamp with time zone default now(),
    state           varchar not null
);

create table IF NOT EXISTS recommendations.drug_drugclass
(
    id_drug_class varchar
        constraint recommendations_drugclass_catalog_id_fk
            references recommendations.drugclass_catalog,
    id_drug        varchar
        constraint recommendations_drug_catalog_id_fk
            references recommendations.drug_catalog,
    knowledgebase varchar,
    timestamp      timestamp with time zone default now(),
    state          varchar not null
);

DROP VIEW IF EXISTS recommendations.drugclass_drug;
CREATE VIEW recommendations.drugclass_drug AS (SELECT DISTINCT * FROM (SELECT dcc.name AS drug_class,
                                                                             dc.name  AS drug
                                                                      FROM recommendations.drug_drugclass AS dd
                                                                               INNER JOIN recommendations.drug_catalog AS dc ON dd.id_drug = dc.id
                                                                               LEFT JOIN recommendations.drugclass_catalog AS dcc
                                                                                         ON dd.id_drug_class = dcc.id
                                                                      UNION
                                                                      (SELECT dcc.name      AS drug_class,
                                                                              null::varchar AS drug
                                                                       FROM recommendations.drugclass_catalog AS dcc)
                                                                      UNION
                                                                      ( SELECT null::varchar AS drug_class,
                                                                               dc.name AS drug
                                                                        FROM recommendations.drug_catalog AS dc)
                                                                     ) AS d
    );

-- Biomarker Sequence Ontology --
create table IF NOT EXISTS recommendations.biomarker_sequence_ontology
(
    id                   varchar                                not null
        constraint biomarker_sequence_ontology_pk
            primary key,
    sequence_ontology_id varchar,
    name                 varchar                                not null,
    definition           varchar,
    knowledgebase        varchar                                not null,
    state                varchar                                not null,
    timestamp            timestamp with time zone default now() not null
);

create index biomarker_sequence_ontology_name_index
    on recommendations.biomarker_sequence_ontology (name);

-- Trials --
CREATE TABLE IF NOT EXISTS recommendations.trial_metadata
(
    id                   uuid                                   not null
        constraint trial_metadata_pk
            primary key,
    knowledgebase        varchar                                not null,
    study_registry       varchar                                not null,
    registry_id          varchar                                not null,
    trial                jsonb                                  not null,
    annotation_data      jsonb,
    annotation_timestamp timestamp with time zone,
    "user"               varchar                                not null,
    timestamp            timestamp with time zone default now() not null,
    version              integer                                not null
);

CREATE TABLE IF NOT EXISTS recommendations.trial_metadata_history
(
    id                   uuid                                   not null,
    knowledgebase        varchar                                not null,
    study_registry       varchar                                not null,
    registry_id          varchar                                not null,
    trial                jsonb                                  not null,
    annotation_data      jsonb,
    annotation_timestamp timestamp with time zone,
    "user"               varchar                                not null,
    timestamp            timestamp with time zone default now() not null,
    version              integer                                not null,
    constraint trial_metadata_history_pk
        primary key (id, version)
);

DROP FUNCTION IF EXISTS recommendations.trial_update_timestamp;
CREATE FUNCTION recommendations.trial_update_timestamp()
    RETURNS TRIGGER AS
$$
BEGIN
    NEW.timestamp = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

DROP TRIGGER IF EXISTS trial_update_timestamp ON recommendations.trial_metadata;
CREATE TRIGGER trial_update_timestamp
    BEFORE UPDATE
    ON
        recommendations.trial_metadata
    FOR EACH ROW
EXECUTE PROCEDURE recommendations.trial_update_timestamp();

DROP TRIGGER IF EXISTS trial_history_update_timestamp ON recommendations.trial_metadata_history;
CREATE TRIGGER trial_history_update_timestamp
    BEFORE UPDATE
    ON
        recommendations.trial_metadata_history
    FOR EACH ROW
EXECUTE PROCEDURE recommendations.trial_update_timestamp();

CREATE VIEW recommendations.teapot_trial AS
SELECT t.id,
       t.version,
       t.knowledgebase,
       t.study_registry,
       t.registry_id,
       t.trial -> 'protocol-section' -> 'identification-module' ->>
       'brief-title'                                                           AS title_short,
       t.trial -> 'protocol-section' -> 'identification-module' ->>
       'official-title'                                                        AS title_official,
       t.trial -> 'protocol-section' -> 'identification-module' ->>
       'acronym'                                                               AS acronym,
       t.trial -> 'protocol-section' -> 'status-module' ->>
       'overall-status'                                                        AS recruiting_status,
       t.trial -> 'protocol-section' -> 'eligibility-module' ->>
       'eligibility-criteria'                                                  AS eligibility_criteria,
       t.trial -> 'protocol-section' -> 'arms-interventions-module' ->
       'arm-groups'                                                            AS arm_groups,
       t.trial -> 'protocol-section' -> 'arms-interventions-module' ->
       'interventions'                                                         AS interventions,
       coalesce(t.annotation_data ->> 'teapot.annotation/phases',
                t.trial -> 'protocol-section' -> 'design-module' ->> 'phases') AS phases,
       t.trial -> 'protocol-section' -> 'description-module' ->>
       'brief-summary'                                                         AS description,
       t.trial -> 'protocol-section' -> 'description-module' ->>
       'detailed-description'                                                  AS description_detailed,
       t.trial -> 'protocol-section' -> 'contacts-locations-module' ->>
       'locations'                                                             AS locations,
       t.trial -> 'protocol-section' -> 'contacts-locations-module' ->>
       'central-contacts'                                                      AS contacts,
       t.annotation_data
FROM recommendations.trial_metadata AS t
WHERE t.knowledgebase = 'TEAPOT';

DROP VIEW IF EXISTS recommendations.sync_state;
CREATE VIEW recommendations.sync_state AS (
                                          SELECT REPLACE(SPLIT_PART(start.text,' (',2),')','') AS start_id,
                                                 REPLACE(SPLIT_PART(finished.text,' (',2),')','') AS finished_id,
                                                 SPLIT_PART(start.text,' (',1) AS start_text,
                                                 SPLIT_PART(finished.text,' (',1) AS finished_text,
                                                 start.timestamp AS start_date,
                                                 finished.timestamp AS finished_date
                                          FROM (SELECT * FROM recommendations.bockbase_log where text ILIKE 'Synchronizing all data started%') AS start
                                                   LEFT JOIN
                                               (SELECT * FROM recommendations.bockbase_log where text ILIKE 'Synchronizing all data finished%') AS finished
                                               ON REPLACE(SPLIT_PART(start.text,' (',2),')','') = REPLACE(SPLIT_PART(finished.text,' (',2),')','')
                                          ORDER BY start_date DESC
                                          LIMIT 1)
;

DROP VIEW IF EXISTS recommendations.sync_state;
CREATE VIEW recommendations.sync_state AS (
                                          SELECT REPLACE(SPLIT_PART(start.text,' (',2),')','') AS start_id,
                                                 REPLACE(SPLIT_PART(finished.text,' (',2),')','') AS finished_id,
                                                 SPLIT_PART(start.text,' (',1) AS start_text,
                                                 SPLIT_PART(finished.text,' (',1) AS finished_text,
                                                 start.timestamp AS start_date,
                                                 finished.timestamp AS finished_date
                                          FROM (SELECT * FROM recommendations.bockbase_log  where text ILIKE 'Synchronizing all data started%') AS  start
                                                   LEFT JOIN
                                               (SELECT * FROM recommendations.bockbase_log where text ILIKE 'Synchronizing all data finished%') AS finished
                                               ON REPLACE(SPLIT_PART(start.text,' (',2),')','') = REPLACE(SPLIT_PART(finished.text,' (',2),')','')
                                          ORDER BY start_date DESC
                                              LIMIT 1)
;

INSERT INTO recommendations.bockbase_log (text, timestamp) VALUES ('Bockbase initialized.', current_timestamp);