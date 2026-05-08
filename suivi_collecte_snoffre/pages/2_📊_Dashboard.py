"""Page Dashboard — vue d'ensemble par agent / section / jour."""
from __future__ import annotations

import pandas as pd
import plotly.express as px
import streamlit as st

from auth import logout_button, require_auth
from db import (
    query_df, saisies_journalieres, stats_agent, stats_section,
)

st.set_page_config(page_title="Dashboard", page_icon="📊", layout="wide")
user = require_auth()

st.sidebar.markdown(f"### 👋 {user['display_name']}")
st.sidebar.caption(f"Rôle : `{user['role']}`")
logout_button()

st.title("📊 Tableau de bord — Progression de la collecte")

# ===== KPIs =====
df_sec = stats_section()
df_ag = stats_agent()

if df_sec.empty:
    st.warning("Aucune donnée à afficher. Importer les Relances dans Admin.")
    st.stop()

total_attendu = int(df_sec["n_attendu"].sum())
total_collecte = int(df_sec["n_collecte"].sum())
pct_global = round(100 * total_collecte / max(total_attendu, 1), 1)

c1, c2, c3, c4 = st.columns(4)
c1.metric("Vars à collecter", f"{total_attendu:,}".replace(",", " "))
c2.metric("Vars collectées", f"{total_collecte:,}".replace(",", " "))
c3.metric("Taux global", f"{pct_global}%")
c4.metric("Reste à faire", f"{total_attendu - total_collecte:,}".replace(",", " "))

st.progress(min(pct_global / 100, 1.0))

st.markdown("---")

# ===== Onglets =====
tab1, tab2, tab3 = st.tabs(["🏷️ Par section", "👥 Par agent", "📅 Par jour"])

with tab1:
    st.subheader("Progression par section")
    if not df_sec.empty:
        fig = px.bar(
            df_sec, x="section", y=["n_collecte", "n_attendu"],
            barmode="overlay", title=None,
            labels={"value": "Variables", "section": "Section",
                    "variable": "État"},
        )
        fig.update_layout(height=350)
        st.plotly_chart(fig, use_container_width=True)
        st.dataframe(df_sec.rename(columns={
            "section": "Section",
            "n_attendu": "À collecter",
            "n_collecte": "Collectées",
            "pct_collecte": "Taux %",
        }), use_container_width=True, hide_index=True)

with tab2:
    st.subheader("Activité par agent")
    if df_ag.empty:
        st.info("Aucune saisie enregistrée pour le moment.")
    else:
        # Reshape pour stacked bar
        df_pv = df_ag.pivot(index="agent", columns="statut",
                            values="n").fillna(0).reset_index()
        for col in ("obtenu", "partiel", "refus", "en_cours", "na"):
            if col not in df_pv.columns:
                df_pv[col] = 0
        df_pv["total"] = df_pv[["obtenu", "partiel", "refus",
                                "en_cours", "na"]].sum(axis=1)
        df_pv = df_pv.sort_values("total", ascending=False)

        fig = px.bar(
            df_pv, x="agent",
            y=["obtenu", "partiel", "refus", "en_cours", "na"],
            title=None,
            labels={"value": "Variables saisies", "agent": "Agent",
                    "variable": "Statut"},
            color_discrete_map={
                "obtenu": "#63BE7B", "partiel": "#FFEB84",
                "refus": "#F8696B", "en_cours": "#9DC3E6",
                "na": "#C0C0C0",
            },
        )
        fig.update_layout(barmode="stack", height=400)
        st.plotly_chart(fig, use_container_width=True)
        st.dataframe(df_pv, use_container_width=True, hide_index=True)

with tab3:
    st.subheader("Activité journalière (14 derniers jours)")
    df_j = saisies_journalieres(jours=14)
    if df_j.empty:
        st.info("Pas encore de saisies dans les 14 derniers jours.")
    else:
        fig = px.line(df_j, x="jour", y="n", color="agent",
                      markers=True,
                      labels={"n": "Saisies", "jour": "Date"})
        fig.update_layout(height=400)
        st.plotly_chart(fig, use_container_width=True)
        st.dataframe(df_j, use_container_width=True, hide_index=True)

st.markdown("---")

# ===== Heatmap section x agent =====
st.subheader("🌡️ Heatmap saisies — Section × Agent")
sql_heat = """
    SELECT section, agent, COUNT(*) AS n
    FROM saisies
    WHERE statut IN ('obtenu','partiel')
    GROUP BY section, agent
"""
df_h = query_df(sql_heat)
if df_h.empty:
    st.info("Pas encore de croisement à afficher.")
else:
    pv = df_h.pivot(index="section", columns="agent", values="n").fillna(0)
    fig = px.imshow(pv, text_auto=True, aspect="auto",
                    color_continuous_scale="Greens", labels=dict(color="Saisies"))
    fig.update_layout(height=400)
    st.plotly_chart(fig, use_container_width=True)
