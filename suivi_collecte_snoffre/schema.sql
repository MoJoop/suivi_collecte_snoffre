-- Schéma Postgres pour Suivi Collecte SN-Offre
-- À exécuter une fois dans le SQL Editor Supabase.

-- 1. Catalogue des relances (1 ligne / section / institution)
CREATE TABLE IF NOT EXISTS relances (
    section          TEXT NOT NULL,
    interview_key    TEXT NOT NULL,
    type_institution TEXT,
    nom_institution  TEXT,
    sigle            TEXT,
    n_manquants      INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (section, interview_key)
);

-- 2. Variables manquantes (1 ligne / variable manquante par institution)
CREATE TABLE IF NOT EXISTS manquants (
    section       TEXT NOT NULL,
    interview_key TEXT NOT NULL,
    var_name      TEXT NOT NULL,
    var_label     TEXT,
    PRIMARY KEY (section, interview_key, var_name),
    FOREIGN KEY (section, interview_key) REFERENCES relances(section, interview_key)
        ON DELETE CASCADE
);

-- 3. Assignations agent -> institution
CREATE TABLE IF NOT EXISTS assignations (
    agent         TEXT NOT NULL,
    section       TEXT NOT NULL,
    interview_key TEXT NOT NULL,
    assigned_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (agent, section, interview_key)
);

-- 4. Saisies des agents (1 ligne / agent / variable / institution / section)
CREATE TABLE IF NOT EXISTS saisies (
    saisie_id      BIGSERIAL PRIMARY KEY,
    agent          TEXT NOT NULL,
    section        TEXT NOT NULL,
    interview_key  TEXT NOT NULL,
    var_name       TEXT NOT NULL,
    statut         TEXT NOT NULL CHECK (statut IN ('obtenu', 'refus', 'partiel', 'en_cours', 'na')),
    valeur_obtenue TEXT,
    commentaire    TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (agent, section, interview_key, var_name)
);

CREATE INDEX IF NOT EXISTS idx_saisies_agent ON saisies(agent);
CREATE INDEX IF NOT EXISTS idx_saisies_statut ON saisies(statut);
CREATE INDEX IF NOT EXISTS idx_saisies_section ON saisies(section);
CREATE INDEX IF NOT EXISTS idx_saisies_date ON saisies(updated_at);

-- 5. Audit / log d'événements
CREATE TABLE IF NOT EXISTS event_log (
    log_id       BIGSERIAL PRIMARY KEY,
    user_login   TEXT NOT NULL,
    action       TEXT NOT NULL,
    payload      JSONB,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Trigger pour MAJ automatique de updated_at sur saisies
CREATE OR REPLACE FUNCTION trg_set_updated_at() RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS saisies_updated_at ON saisies;
CREATE TRIGGER saisies_updated_at
    BEFORE UPDATE ON saisies
    FOR EACH ROW
    EXECUTE FUNCTION trg_set_updated_at();
