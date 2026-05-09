"""Couche d'accès Postgres (Neon) via psycopg 3."""
from __future__ import annotations

import json
from contextlib import contextmanager
from typing import Any, Iterable

import pandas as pd
import psycopg
import streamlit as st
from psycopg.rows import dict_row


def get_dsn() -> str:
    """Retourne l'URL de connexion. Affiche un message clair si absente."""
    dsn = ""
    try:
        if "DATABASE_URL" in st.secrets:
            dsn = str(st.secrets["DATABASE_URL"]).strip()
    except Exception:
        pass
    if not dsn:
        st.error("⛔ `DATABASE_URL` absent des secrets.")
        st.markdown(
            "**Sur Streamlit Cloud** : `⋮ → Settings → Secrets` puis ajouter "
            "la 1ère ligne :\n\n"
            "```toml\n"
            "DATABASE_URL = \"postgresql://neondb_owner:MDP@ep-xxx.eu-central-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require\"\n"
            "```\n\n"
            "**En local** : éditer `.streamlit/secrets.toml`."
        )
        st.stop()
    return dsn


@contextmanager
def conn():
    try:
        with psycopg.connect(get_dsn(), autocommit=False,
                              row_factory=dict_row, connect_timeout=10) as cn:
            yield cn
    except psycopg.OperationalError as exc:
        st.error(f"⛔ Connexion à la base de données impossible : {exc}")
        st.info(
            "Causes possibles :\n"
            "- Neon en pause depuis longtemps : recharge la page (≤2s).\n"
            "- `DATABASE_URL` invalide : vérifie le mot de passe et l'host.\n"
            "- Réseau bloqué côté serveur Streamlit Cloud."
        )
        st.stop()


def query(sql: str, params: tuple | None = None) -> list[dict]:
    with conn() as cn, cn.cursor() as cur:
        cur.execute(sql, params or ())
        try:
            return cur.fetchall()
        except psycopg.ProgrammingError:
            return []


def query_df(sql: str, params: tuple | None = None) -> pd.DataFrame:
    try:
        rows = query(sql, params)
    except psycopg.errors.UndefinedTable as exc:
        st.error(f"⛔ Schéma de base incomplet : {exc}")
        st.markdown(
            "Va sur le **SQL Editor** de [console.neon.tech](https://console.neon.tech) "
            "et exécute le contenu de `schema.sql` (5 tables + 1 trigger)."
        )
        st.stop()
    return pd.DataFrame(rows)


def execute(sql: str, params: tuple | None = None) -> int:
    try:
        with conn() as cn, cn.cursor() as cur:
            cur.execute(sql, params or ())
            cn.commit()
            return cur.rowcount
    except psycopg.errors.UndefinedTable as exc:
        st.error(f"⛔ Schéma de base incomplet : {exc}")
        st.stop()


def executemany(sql: str, rows: Iterable[tuple]) -> int:
    rows = list(rows)
    if not rows:
        return 0
    try:
        with conn() as cn, cn.cursor() as cur:
            cur.executemany(sql, rows)
            cn.commit()
            return cur.rowcount
    except psycopg.errors.UndefinedTable as exc:
        st.error(f"⛔ Schéma de base incomplet : {exc}")
        st.stop()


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


def log_event(user_login: str, action: str,
              payload: dict[str, Any] | None = None) -> None:
    try:
        execute(
            "INSERT INTO event_log (user_login, action, payload) "
            "VALUES (%s, %s, %s::jsonb)",
            (user_login, action, json.dumps(payload or {}, ensure_ascii=False)),
        )
    except Exception:
        # Ne JAMAIS faire planter l'app pour un échec de log
        pass


# ---------- Helpers domaine ----------

def get_assigned_institutions(agent: str) -> pd.DataFrame:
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
    sql = """
        SELECT var_name, var_label
        FROM manquants
        WHERE section = %s AND interview_key = %s
        ORDER BY var_name
    """
    return query_df(sql, (section, interview_key))


def get_saisies(agent: str, section: str, interview_key: str) -> pd.DataFrame:
    sql = """
        SELECT var_name, statut, valeur_obtenue, commentaire, updated_at
        FROM saisies
        WHERE agent = %s AND section = %s AND interview_key = %s
    """
    return query_df(sql, (agent, section, interview_key))


def stats_agent(agent: str | None = None) -> pd.DataFrame:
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
