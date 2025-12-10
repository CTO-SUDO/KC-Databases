SELECT 'CREATE DATABASE customer_data'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'customer_data')
\gexec

\c customer_data

DROP SCHEMA IF EXISTS customer_data cascade;
CREATE SCHEMA IF NOT EXISTS customer_data;

create table if not exists customer_data.drug
(
    "Drug" text not null
        constraint drug_pk
            primary key
);

create unique index if not exists drug_drug_uindex
    on customer_data.drug ("Drug");

create table if not exists customer_data.drugclass
(
    "Drug_class" text not null
        constraint drugclass_pk
            primary key
);

create unique index if not exists drugclass_drug_class_uindex
    on customer_data.drugclass ("Drug_class");

create table if not exists customer_data.drugclass_drug
(
    drug_class text,
    drug       text
);

create table if not exists customer_data.gene_list
(
    entrez_id             text,
    hugo_symbol           text,
    gene_name             text,
    hgnc_symbols          text,
    oncokb_id             text,
    cancer_consensus_gene text,
    druggable_genes       boolean,
    goi_expression        boolean,
    germline_list         text,
    baskets               boolean,
    basket                text,
    variant               text
);

create table if not exists customer_data.important_genes
(
    gene               varchar               not null
        constraint important_genes_pkey
            primary key,
    druggable          boolean default false not null,
    goiexpression      boolean default false not null,
    goi                boolean default false,
    cancer_gene_census boolean default false,
    actionable         boolean default false,
    cosmic             boolean default false
);

create table if not exists customer_data.own_biomarker_descriptions
(
    name        varchar,
    description varchar,
    category    varchar,
    reference   varchar
);

create table if not exists customer_data.trials
(
    nct_id        text,
    trial         text,
    description   text,
    availablility text,
    url           text
);
