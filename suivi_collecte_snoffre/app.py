"""Suivi Collecte SN-Offre — page d'accueil + login."""
from __future__ import annotations

import streamlit as st

from auth import logout_button, require_auth
from db import query_df, stats_section

st.set_page_config(
    page_title="Suivi Collecte SN-Offre",
    page_icon="📋",
    layout="centered",
    initial_sidebar_state="auto",
)

user = require_auth()

# ===== Sidebar =====
st.sidebar.markdown(f"### 👋 {user['display_name']}")
st.sidebar.caption(f"Rôle : `{user['role']}`")
logout_button()

# ===== Page d'accueil =====
st.title("📋 Suivi Collecte SN-Offre")
st.caption(
    "Plateforme de suivi journalier des relances par les enquêteurs — "
    "BCEAO / Étude offre de services financiers UEMOA."
)

st.markdown("---")

# Vue d'ensemble
try:
    df_sec = stats_section()
except Exception as exc:
    st.error(f"Connexion BD impossible : {exc}")
    st.info(
        "Vérifie `DATABASE_URL` dans Streamlit Cloud → Settings → Secrets, "
        "puis exécute `schema.sql` dans Supabase."
    )
    st.stop()

if df_sec.empty:
    st.warning(
        "Aucune relance n'est encore chargée dans la base. "
        "Va dans **⚙️ Admin** pour importer les fichiers `Relance_*.xlsx`."
    )
else:
    st.subheader("📈 Progression globale")
    total_attendu = int(df_sec["n_attendu"].sum())
    total_collecte = int(df_sec["n_collecte"].sum())
    pct = round(100 * total_collecte / max(total_attendu, 1), 1)
    c1, c2, c3 = st.columns(3)
    c1.metric("Vars manquantes (à collecter)", f"{total_attendu:,}".replace(",", " "))
    c2.metric("Vars déjà collectées", f"{total_collecte:,}".replace(",", " "))
    c3.metric("Taux global", f"{pct}%")
    st.progress(min(pct / 100, 1.0))

    st.subheader("📊 Détail par section")
    df_sec_disp = df_sec.rename(columns={
        "section": "Section",
        "n_attendu": "À collecter",
        "n_collecte": "Collectées",
        "pct_collecte": "Taux %",
    })
    st.dataframe(df_sec_disp, use_container_width=True, hide_index=True)

st.markdown("---")
st.markdown(
    """
    ### 🧭 Navigation

    - **📥 Saisie** — Pour les enquêteurs : noter ce qui a été collecté aujourd'hui.
    - **📊 Dashboard** — Vue d'ensemble par agent / section / jour.
    - **⬇️ Export** — Téléchargement CSV (compatible pipeline d'apurement).
    - **⚙️ Admin** — Réservé `mama_diop` : import des fichiers, assignations.
    """
)
