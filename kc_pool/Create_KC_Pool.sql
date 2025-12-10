SELECT 'CREATE DATABASE kc_pool' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'kc_pool')\gexec

\c kc_pool

CREATE SCHEMA IF NOT EXISTS pool;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
ALTER EXTENSION "uuid-ossp" SET SCHEMA public;

CREATE TYPE pool.state AS ENUM ('new', 'changed', 'deprecated', 'unchanged');

-- Function to make each entry in an array unique --
create or replace function array_unique(arr anyarray)
    returns anyarray as $body$
select array( select distinct unnest($1) )
$body$ language 'sql';

create table IF NOT EXISTS pool.used_patients
(
    pid                   varchar  UNIQUE  not null,
    used                    boolean not null DEFAULT true,
    entry_date timestamp NOT NULL DEFAULT current_timestamp
);
CREATE UNIQUE INDEX IF NOT EXISTS used_patients_unique_index ON pool.used_patients (pid);;

create table IF NOT EXISTS pool.logs
(
    state                   varchar    not null,
    date                    timestamp not null DEFAULT current_timestamp
);

CREATE TABLE IF NOT EXISTS pool.patients(
                                            pid varchar(32) unique not null,
                                            gender varchar(16),
                                            first_name varchar(64),
                                            last_name varchar(64),
                                            birthdate date,
                                            site varchar(128),
                                            applicant varchar(128),
                                            entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                            state pool.state NOT NULL DEFAULT 'new',
                                            PRIMARY KEY (pid)
);

CREATE TABLE IF NOT EXISTS pool.samples(
                                           sample varchar(64) unique not null,
                                           pid varchar(32) not null,
                                           sequencing varchar(64),
                                           sequenced boolean,
                                           documentation_date timestamp ,
                                           entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                           state pool.state NOT NULL DEFAULT 'new',
                                           PRIMARY KEY (sample),
                                           FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                               ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS samples_pid_index ON pool.samples(pid);

CREATE TABLE IF NOT EXISTS pool.clinical_parameter(
                                                      id uuid unique not null,
                                                      pid varchar(32) not null,
                                                      type varchar(32),
                                                      value varchar(256),
                                                      sample varchar(64),
                                                      documentation_date timestamp ,
                                                      entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                                      state pool.state NOT NULL DEFAULT 'new',
                                                      PRIMARY KEY (id),
                                                      FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                          ON DELETE CASCADE,
                                                      FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                          ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS clinical_parameter_pid_index ON pool.clinical_parameter(pid);
CREATE INDEX IF NOT EXISTS clinical_parameter_sample_index ON pool.clinical_parameter(sample);

CREATE TABLE IF NOT EXISTS pool.diagnosis(
                                             id uuid unique not null,
                                             pid varchar(32) not null,
                                             diagnosis_type varchar(32),
                                             diagnosis_value varchar(256),
                                             entity varchar(256),
                                             sample varchar(64),
                                             documentation_date timestamp ,
                                             entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                             state pool.state NOT NULL DEFAULT 'new',
                                             PRIMARY KEY (id),
                                             FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                 ON DELETE CASCADE,
                                             FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                 ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS diagnosis_pid_index ON pool.diagnosis(pid);
CREATE INDEX IF NOT EXISTS diagnosis_sample_index ON pool.diagnosis(sample);

CREATE TABLE IF NOT EXISTS pool.lesion(
                                          id uuid unique not null,
                                          pid varchar(32) not null,
                                          lesion varchar(256),
                                          lesion_type varchar(256),
                                          sample varchar(64),
                                          documentation_date timestamp ,
                                          entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                          state pool.state NOT NULL DEFAULT 'new',
                                          PRIMARY KEY (id),
                                          FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                              ON DELETE CASCADE,
                                          FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                              ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS lesion_pid_index ON pool.lesion(pid);
CREATE INDEX IF NOT EXISTS lesion_sample_index ON pool.lesion(sample);

CREATE TABLE IF NOT EXISTS pool.morphology(
                                              id uuid unique not null,
                                              pid varchar(32) not null,
                                              morphology_type varchar(32),
                                              morphology_value varchar(256),
                                              sample varchar(64),
                                              tumor_content	varchar(256),
                                              grading varchar(256),
                                              documentation_date timestamp ,
                                              state pool.state NOT NULL DEFAULT 'new',
                                              entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                              PRIMARY KEY (id),
                                              FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                  ON DELETE CASCADE,
                                              FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                  ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS morphology_pid_index ON pool.morphology(pid);
CREATE INDEX IF NOT EXISTS morphology_sample_index ON pool.morphology(sample);

CREATE TABLE IF NOT EXISTS pool.therapy(
                                           id uuid unique not null,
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
                                           entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                           state pool.state NOT NULL DEFAULT 'new',
                                           PRIMARY KEY (id),
                                           FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                               ON DELETE CASCADE,
                                           FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                               ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS therapy_pid_index ON pool.therapy(pid);
CREATE INDEX IF NOT EXISTS therapy_sample_index ON pool.therapy(sample);

CREATE TABLE IF NOT EXISTS pool.pharmacogenomic_result(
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
                                                          state pool.state NOT NULL DEFAULT 'new',
                                                          PRIMARY KEY (id),
                                                          FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                              ON DELETE CASCADE,
                                                          FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                              ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS pharmacogenomic_result_pid_index ON pool.pharmacogenomic_result(pid);
CREATE INDEX IF NOT EXISTS pharmacogenomic_result_sample_index ON pool.pharmacogenomic_result(sample);

CREATE TABLE IF NOT EXISTS pool.pharmacogenomic_recommendation(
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
                                                                  state pool.state NOT NULL DEFAULT 'new',
                                                                  PRIMARY KEY (id),
                                                                  FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                                      ON DELETE CASCADE,
                                                                  FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                                      ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS pharmacogenomic_recommendation_pid_index ON pool.pharmacogenomic_recommendation(pid);
CREATE INDEX IF NOT EXISTS pharmacogenomic_recommendation_sample_index ON pool.pharmacogenomic_recommendation(sample);

CREATE TABLE IF NOT EXISTS pool.hla_typing(
                                              id       uuid unique not null,
                                              pid varchar(32) not null,
                                              sample varchar(64),
                                              hla_locus varchar(64),
                                              hla_sample_name varchar(64),
                                              hla_sample_value varchar(64),
                                              documentation_date                     timestamp not null DEFAULT CURRENT_TIMESTAMP,
                                              entry_date                     timestamp not null DEFAULT CURRENT_TIMESTAMP,
                                              state pool.state NOT NULL DEFAULT 'new',
                                              PRIMARY KEY (id),
                                              FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                  ON DELETE CASCADE,
                                              FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                  ON DELETE CASCADE
);


CREATE TABLE IF NOT EXISTS pool.integrated_biomarker(
                                                        id uuid unique not null,
                                                        pid varchar(32) not null,
                                                        sample			varchar(64) not null,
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
                                                        entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                                        state pool.state NOT NULL DEFAULT 'new',
                                                        PRIMARY KEY (id),
                                                        FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                            ON DELETE CASCADE,
                                                        FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                            ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS integrated_biomarker_pid_index ON pool.integrated_biomarker(pid);
CREATE INDEX IF NOT EXISTS integrated_biomarker_sample_index ON pool.integrated_biomarker(sample);

CREATE TABLE IF NOT EXISTS pool.cnv_plot(
                                            id uuid unique not null,
                                            pid varchar(32) not null,
                                            sample			varchar(64),
                                            cnv_plot_file			bytea,
                                            cnv_plot_file_name		varchar(1024),
                                            cnv_plot_file_type			varchar(64),
                                            date_cnv_plot_file			timestamp,
                                            cnv_plot_file_size			numeric,
                                            cnv_plot_baf			boolean,
                                            documentation_date				timestamp,
                                            entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                            state pool.state NOT NULL DEFAULT 'new',
                                            PRIMARY KEY (id),
                                            FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                ON DELETE CASCADE,
                                            FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS cnv_plot_pid_index ON pool.cnv_plot(pid);
CREATE INDEX IF NOT EXISTS cnv_plot_sample_index ON pool.cnv_plot(sample);

CREATE TABLE IF NOT EXISTS pool.mbm_files(
                                             id uuid unique not null,
                                             pid varchar(32) not null,
                                             sample			varchar(128),
                                             file_data		bytea,
                                             file_name		varchar(1024),
                                             file_type			varchar(128),
                                             file_date			timestamp,
                                             file_size			numeric,
                                             documentation_date				timestamp,
                                             entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                             state pool.state NOT NULL DEFAULT 'new',
                                             PRIMARY KEY (id),
                                             FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                 ON DELETE CASCADE,
                                             FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                 ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mbm_files_pid_index ON pool.mbm_files(pid);
CREATE INDEX IF NOT EXISTS mbm_files_index ON pool.mbm_files(sample);

CREATE TABLE IF NOT EXISTS pool.methylation_classifier(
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
                                            state pool.state NOT NULL DEFAULT 'new',
                                            PRIMARY KEY (id),
                                            FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                ON DELETE CASCADE,
                                            FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS methylation_classifier_pid_index ON pool.methylation_classifier(pid);
CREATE INDEX IF NOT EXISTS methylation_classifier_sample_index ON pool.methylation_classifier(sample);

CREATE TABLE IF NOT EXISTS pool.mutational_signature(
                                                        id uuid unique not null,
                                                        pid varchar(32) not null,
                                                        sample			varchar(64) not null,
                                                        mutational_signature_sample				varchar(64),
                                                        normalised_upper_border	numeric,
                                                        mutational_signature		varchar(16),
                                                        relative_upper_border		numeric,
                                                        relative_lower_border		numeric,
                                                        normalised_lower_border		numeric,
                                                        normalised_exposure		numeric,
                                                        exposure				numeric,
                                                        lower_border			numeric,
                                                        upper_border			numeric,
                                                        documentation_date				timestamp,
                                                        entry_date timestamp NOT NULL DEFAULT current_timestamp,
                                                        state pool.state NOT NULL DEFAULT 'new',
                                                        PRIMARY KEY (id),
                                                        FOREIGN KEY (pid) REFERENCES pool.patients(pid)
                                                            ON DELETE CASCADE,
                                                        FOREIGN KEY (sample) REFERENCES pool.samples(sample)
                                                            ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mutational_signature_pid_index ON pool.mutational_signature(pid);
CREATE INDEX IF NOT EXISTS mutational_signature_sample_index ON pool.mutational_signature(sample);

CREATE TABLE IF NOT EXISTS pool.generic_genetic_biomarker
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    gene varchar(128),
    alterations jsonb,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS generic_genetic_biomarker_pid_index ON pool.mutational_signature(pid);
CREATE INDEX IF NOT EXISTS generic_genetic_biomarker_sample_index ON pool.mutational_signature(sample);

CREATE TABLE IF NOT EXISTS pool.maf
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    transcript				varchar(1028),
    variant_classification		varchar(1028),
    chromosome			varchar(128),
    variant_type			varchar(32),
    start				integer,
    "end"				integer,
    ref_seq				varchar(1028),
    ref_allele				varchar(1028),
    tumor_seq_allele_1		varchar(1028),
    tumor_seq_allele_2		varchar(1028),
    variant_on_gene			varchar(256),
    variant_on_protein			varchar(256),
    dbsnp				varchar(4096),
    n_depth				integer,
    t_depth				integer,
    allele_frequency				numeric,
    protein_position			varchar(1028),
    codons				varchar(1028),
    strand				varchar(8),
    consequence			varchar(1028),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS maf_pid_index ON pool.maf(pid);
CREATE INDEX IF NOT EXISTS maf_sample_index ON pool.maf(sample);

CREATE TABLE IF NOT EXISTS pool.platypus_germline_indel
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    chromosome			varchar(128),
    position				integer,
    dbsnp				varchar(4096),
    base_alt				varchar(256),
    base_ref				varchar(256),
    filter				varchar(256),
    control_dna_af			numeric,
    exonic_classification		varchar(256),
    annovar_transcripts		varchar(4096),
    annovar_function		varchar(4096),
    tumor_dna_af			numeric,
    confidence				integer,
    classification			varchar(256),
    tumor_rna_af			numeric,
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS platypus_germline_indel_pid_index ON pool.platypus_germline_indel(pid);
CREATE INDEX IF NOT EXISTS platypus_germline_indel_sample_index ON pool.platypus_germline_indel(sample);

CREATE TABLE IF NOT EXISTS pool.platypus_indel
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    chromosome			varchar(128),
    position				integer,
    dbsnp				varchar(4096),
    base_alt				varchar(256),
    base_ref				varchar(256),
    filter				varchar(256),
    exonic_classification		varchar(256),
    annovar_transcripts		varchar(4096),
    annovar_function		varchar(4096),
    tumor_rna_af			numeric,
    tumor_dna_af			numeric,
    confidence				integer,
    classification			varchar(256),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS platypus_indel_pid_index ON pool.platypus_indel(pid);
CREATE INDEX IF NOT EXISTS platypus_indel_sample_index ON pool.platypus_indel(sample);

CREATE TABLE IF NOT EXISTS pool.mpileup_germline_snv
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    chromosome			varchar(128),
    position				integer,
    dbsnp				varchar(4096),
    base_alt				varchar(256),
    base_ref				varchar(256),
    filter				varchar(256),
    tumor_dna_af			numeric(256),
    annovar_transcripts		varchar(4096),
    annovar_function		varchar(4096),
    exonic_classification		varchar(256),
    tumor_rna_af			numeric,
    control_dna_af			numeric,
    reclassification			varchar(256),
    confidence				integer,
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mpileup_germline_snv_pid_index ON pool.mpileup_germline_snv(pid);
CREATE INDEX IF NOT EXISTS mpileup_germline_snv_sample_index ON pool.mpileup_germline_snv(sample);

CREATE TABLE IF NOT EXISTS pool.mpileup_snv
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    chromosome			varchar(128),
    annovar_transcripts		varchar(4096),
    annovar_function		varchar(4096),
    exonic_classification		varchar(256),
    position				integer,
    base_alt				varchar(256),
    base_ref				varchar(256),
    tumor_rna_af			numeric,
    tumor_dna_af			numeric,
    control_dna_af numeric,
    reclassification			varchar(256),
    confidence				integer,
    dbsnp				varchar(4096),
    filter				varchar(256),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS mpileup_snv_pid_index ON pool.mpileup_snv(pid);
CREATE INDEX IF NOT EXISTS mpileup_snv_sample_index ON pool.mpileup_snv(sample);

CREATE TABLE IF NOT EXISTS pool.platypus_gsmvs
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    genes				varchar(128)[],
    ref_genome			varchar(16),
    chromosome			varchar(128),
    position				integer,
    transcript				varchar(256),
    variant_on_gene			varchar(256),
    variant_on_protein			varchar(256),
    tumor_dna_af			numeric,
    control_dna_af			numeric,
    tumor_rna_af			numeric,
    vep_most_severe_consequence	varchar(256),
    charger_score			varchar(256),
    charger_summary			varchar(4096),
    clinvar_pathogenicity		varchar(256),
    all_functional_consensus		varchar(1028),
    cadd_phred			varchar(256),
    impact				varchar(256),
    charger_classification		varchar(256),
    rna_variant_expression		varchar(256),
    max_gnom_ad_af			varchar(256),
    base_alt				varchar(256),
    base_ref				varchar(256),
    acmg_classification		varchar(256),
    variant_classification		varchar(256),
    filter				varchar(256),
    clinvar_traits			varchar(4096),
    clnid	varchar(256),
    cln_inclusion_status	varchar(256),
    clnrevstat	varchar(256),
    clnsig	varchar(256),
    clnsigconf	varchar(256),
    hgnc_url	varchar(256),
    hgvsg_exon_intron	varchar(256),
    max_gnom_ad_ac	varchar(256),
    max_gnom_ad_homo	varchar(256),
    max_lc_lf	varchar(256),
    tumor_sample	varchar(256),
    splice_ai_ds_gt_04	varchar(256),
    splice_ai_ds_gt_09	varchar(256),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS platypus_gsmvs_pid_index ON pool.platypus_gsmvs(pid);
CREATE INDEX IF NOT EXISTS platypus_gsmvs_sample_index ON pool.platypus_gsmvs(sample);

CREATE TABLE IF NOT EXISTS pool.bedtools_rpkm
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    gene				varchar(128),
    ref_genome			varchar(16),
    expression				numeric,
    fold_change			numeric,
    z_score				numeric,
    rpkm_rank				integer,
    reference_cohort			varchar(16),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS bedtools_rpkm_pid_index ON pool.bedtools_rpkm(pid);
CREATE INDEX IF NOT EXISTS bedtools_rpkm_sample_index ON pool.bedtools_rpkm(sample);

CREATE TABLE IF NOT EXISTS pool.arriba_fusion
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    ref_genome			varchar(16),
    genes				varchar(128)[],
    breakpoint				integer,
    reads				integer,
    fusion_nr				varchar(32),
    chromosome			varchar(128),
    start				integer,
    "end"				integer,
    strand				varchar(8),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS arriba_fusion_pid_index ON pool.arriba_fusion(pid);
CREATE INDEX IF NOT EXISTS arriba_fusion_sample_index ON pool.arriba_fusion(sample);

CREATE TABLE IF NOT EXISTS pool.fusions
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    ref_genome			varchar(16),
    pipeline varchar(64),
    chromosome_1			varchar(128),
    chromosome_2			varchar(128),
    breakpoint_1 integer,
    breakpoint_2 integer,
    closest_genomic_breakpoint_1 varchar(64),
    closest_genomic_breakpoint_2 varchar(64),
    confidence varchar(64),
    coverage_1 integer,
    coverage_2 integer,
    direction_1 varchar(64),
    direction_2 varchar(64),
    discordant_mates integer,
    filters varchar(256),
    fusion_transcript varchar(2058),
    genes_1 varchar(128)[],
    genes_2 varchar(128)[],
    peptide_sequence varchar(2058),
    read_identifiers varchar(2058),
    reading_frame varchar(128),
    retained_protein_domains varchar(2058),
    site_1 varchar(128),
    site_2 varchar(128),
    split_reads_1 integer,
    split_reads_2 integer,
    strand_1 varchar(8),
    strand_2 varchar(8),
    tags varchar(128),
    transcript_id_1 varchar(128),
    transcript_id_2 varchar(128),
    "type" varchar(128),
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS fusions_id_index ON pool.fusions(pid);
CREATE INDEX IF NOT EXISTS fusions_sample_index ON pool.fusions(sample);

CREATE TABLE IF NOT EXISTS pool.aceseq_cnv
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    ref_genome			varchar(16),
    genes				varchar(128)[],
    tcn					numeric,
    cnv_type				varchar(32),
    chromosome			varchar(128),
    start				integer,
    "end"			integer,
    length				integer,
    bp_genes				varchar(4048),
    ploidy				integer,
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS aceseq_cnv_pid_index ON pool.aceseq_cnv(pid);
CREATE INDEX IF NOT EXISTS aceseq_cnv_sample_index ON pool.aceseq_cnv(sample);

CREATE TABLE IF NOT EXISTS pool.cnvkit_cnv
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    ref_genome			varchar(16),
    genes				varchar(128)[],
    tcn					numeric,
    cnv_type				varchar(32),
    chromosome			varchar(128),
    start				integer,
    "end"				integer,
    length				integer,
    ploidy				integer,
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS cnvkit_cnv_pid_index ON pool.cnvkit_cnv(pid);
CREATE INDEX IF NOT EXISTS cnvkit_cnv_sample_index ON pool.cnvkit_cnv(sample);

CREATE TABLE IF NOT EXISTS pool.sophia_sv
(
    id uuid unique not null,
    pid varchar(32) not null,
    sample			varchar(64) not null,
    ref_genome			varchar(16),
    genes_1				varchar(128)[],
    genes_2				varchar(128)[],
    chromosome_1			varchar(128),
    chromosome_2			varchar(128),
    position_1				integer,
    position_2				integer,
    sv_type				varchar(32),
    direct_fusion_candidates		varchar(4096),
    event_score			integer,
    event_size				integer,
    documentation_date				timestamp,
    entry_date timestamp NOT NULL DEFAULT current_timestamp,
    state pool.state NOT NULL DEFAULT 'new',
    PRIMARY KEY (id),
    FOREIGN KEY (pid) REFERENCES pool.patients(pid)
        ON DELETE CASCADE,
    FOREIGN KEY (sample) REFERENCES pool.samples(sample)
        ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS sophia_sv_pid_index ON pool.sophia_sv(pid);
CREATE INDEX IF NOT EXISTS sophia_sv_sample_index ON pool.sophia_sv(sample);

INSERT INTO pool.logs (state, date) VALUES ('Pool initialized.', current_timestamp);