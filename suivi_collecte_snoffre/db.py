"""Couche d'accès Postgres (Supabase) via psycopg 3."""
from __future__ import annotations

import json
from contextlib import contextmanager
from typing import Any, Iterable

import pandas as pd
import psycopg
import streamlit as st
from psycopg.rows import dict_row


def get_dsn() -> str:
    if "DATABASE_URL" not in st.secrets:
        st.error("`DATABASE_URL` manquant dans `.streamlit/secrets.toml`.")
        st.stop()
    return st.secrets["DATABASE_URL"]


@contextmanager
def conn():
    with psycopg.connect(get_dsn(), autocommit=False, row_factory=dict_row) as cn:
        yield cn


def query(sql: str, params: tuple | None = None) -> list[dict]:
    with conn() as cn, cn.cursor() as cur:
        cur.execute(sql, params or ())
        try:
            return cur.fetchall()
        except psycopg.ProgrammingError:
            return []


def query_df(sql: str, params: tuple | None = None) -> pd.DataFrame:
    rows = query(sql, params)
    return pd.DataFrame(rows)


def execute(sql: str, params: tuple | None = None) -> int:
    with conn() as cn, cn.cursor() as cur:
        cur.execute(sql, params or ())
        cn.commit()
        return cur.rowcount


def executemany(sql: str, rows: Iterable[tuple]) -> int:
    with conn() as cn, cn.cursor() as cur:
        cur.executemany(sql, rows)
        cn.commit()
        return cur.rowcount


def upsert_saisie(agent: str, section: str, interview_key: str,
                  var_name: str, statut: str,
                  valeur_obtenue: str | None,
                  commentaire: str | None) -> None:
    sql = """
        INSERT INTO saisies (agent, section, interview_key, var_name,
                             statut, valeur_obtenue, commentaire)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (agent, section, interview_key, var_name) DO UPDATE
        SET statut = EXCLUDED.statut,
            valeur_obtenue = EXCLUDED.valeur_obtenue,
            commentaire = EXCLUDED.commentaire,
            updated_at = NOW()
    """
    execute(sql, (agent, section, interview_key, var_name,
                  statut, valeur_obtenue, commentaire))


def log_event(user_login: str, action: str, payload: dict[str, Any] | None = None) -> None:
    execute(
        "INSERT INTO event_log (user_login, action, payload) VALUES (%s, %s, %s::jsonb)",
        (user_login, action, json.dumps(payload or {}, ensure_ascii=False)),
    )


# ---------- Helpers domaine ----------

def get_assigned_institutions(agent: str) -> pd.DataFrame:
    """Liste des institutions assignées à un agent."""
    sql = """
        SELECT a.section, a.interview_key, r.type_institution,
               r.nom_institution, r.sigle, r.n_manquants
        FROM assignations a
        JOIN relances r USING (section, interview_key)
        WHERE a.agent = %s
        ORDER BY a.section, r.nom_institution
    """
    return query_df(sql, (agent,))


def get_manquants(section: str, interview_key: str) -> pd.DataFrame:
    """Variables manquantes d'une institution dans une section."""
    sql = """
        SELECT var_name, var_label
        FROM manquants
        WHERE section = %s AND interview_key = %s
        ORDER BY var_name
    """
    return query_df(sql, (section, interview_key))


def get_saisies(agent: str, section: str, interview_key: str) -> pd.DataFrame:
    """Saisies déjà faites par un agent pour une institution."""
    sql = """
        SELECT var_name, statut, valeur_obtenue, commentaire, updated_at
        FROM saisies
        WHERE agent = %s AND section = %s AND interview_key = %s
    """
    return query_df(sql, (agent, section, interview_key))


def stats_agent(agent: str | None = None) -> pd.DataFrame:
    """Statistiques par agent : nb de saisies par statut."""
    where = "WHERE agent = %s" if agent else ""
    params = (agent,) if agent else None
    sql = f"""
        SELECT agent, statut, COUNT(*) AS n
        FROM saisies
        {where}
        GROUP BY agent, statut
        ORDER BY agent, statut
    """
    return query_df(sql, params)


def stats_section() -> pd.DataFrame:
    """Progression globale par section : manquants vs collectés."""
    sql = """
        WITH attendu AS (
            SELECT section, COUNT(*) AS n_attendu
            FROM manquants
            GROUP BY section
        ),
        collecte AS (
            SELECT section, COUNT(*) AS n_collecte
            FROM saisies
            WHERE statut IN ('obtenu','partiel')
            GROUP BY section
        )
        SELECT a.section,
               a.n_attendu,
               COALESCE(c.n_collecte, 0) AS n_collecte,
               ROUND(100.0 * COALESCE(c.n_collecte, 0) / NULLIF(a.n_attendu,0), 1)
                   AS pct_collecte
        FROM attendu a
        LEFT JOIN collecte c USING (section)
        ORDER BY a.section
    """
    return query_df(sql)


def saisies_journalieres(jours: int = 14) -> pd.DataFrame:
    sql = f"""
        SELECT DATE(updated_at) AS jour, agent, COUNT(*) AS n
        FROM saisies
        WHERE updated_at >= NOW() - INTERVAL '{int(jours)} days'
        GROUP BY DATE(updated_at), agent
        ORDER BY jour, agent
    """
    return query_df(sql)


def export_corrections() -> pd.DataFrame:
    """Export au format compatible tools/corrections.csv (pipeline d'apurement).

    Renvoie : interview__id-equiv (interview_key), roster, var, action, new_value
    Filtre : statut = 'obtenu' avec valeur_obtenue non vide.
    """
    sql = """
        SELECT s.section,
               s.interview_key  AS interview__key,
               r.nom_institution,
               r.sigle,
               s.var_name AS variable,
               'replace' AS action,
               s.valeur_obtenue AS new_value,
               s.statut,
               s.agent,
               s.commentaire,
               s.updated_at
        FROM saisies s
        LEFT JOIN relances r USING (section, interview_key)
        WHERE s.statut = 'obtenu' AND s.valeur_obtenue IS NOT NULL
          AND s.valeur_obtenue <> ''
        ORDER BY s.updated_at DESC
    """
    return query_df(sql)
