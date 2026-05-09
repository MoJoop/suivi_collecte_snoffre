"""Page Admin — import des Relances, gestion des assignations, reset."""
from __future__ import annotations

import pandas as pd
import streamlit as st

from auth import list_agents, logout_button, require_role
from data_loader import SECTION_FILES, load_excel
from db import execute, executemany, query_df

st.set_page_config(page_title="Admin", page_icon="⚙️", layout="wide")
user = require_role("admin")

st.sidebar.markdown(f"### 👋 {user['display_name']}")
st.sidebar.caption(f"Rôle : `{user['role']}`")
logout_button()

st.title("⚙️ Administration")

tab_import, tab_assign, tab_reset = st.tabs([
    "📤 Import Relances", "👥 Assignations", "🧹 Maintenance"
])

# ============ IMPORT ============
with tab_import:
    st.subheader("Import des fichiers `Relance_*.xlsx`")
    st.caption(
        "Glisse-dépose les fichiers générés par "
        "`tools/relance_manquants.py` du pipeline d'apurement principal. "
        "Chaque fichier est associé à une section selon son nom."
    )

    files = st.file_uploader(
        "Sélectionner un ou plusieurs fichiers",
        type=["xlsx"], accept_multiple_files=True,
    )
    if files:
        results = []
        for f in files:
            sec = SECTION_FILES.get(f.name)
            if not sec:
                st.warning(f"⚠️  {f.name} : nom non reconnu (attendu parmi "
                           f"{list(SECTION_FILES)})")
                continue
            try:
                info = load_excel(f, sec)
                results.append(info)
                st.success(
                    f"✅ {f.name} chargé : {info['n_relances']} institutions, "
                    f"{info['n_manquants']} variables manquantes."
                )
            except Exception as exc:
                st.error(f"❌ {f.name} : {exc}")
        if results:
            st.dataframe(pd.DataFrame(results), use_container_width=True,
                         hide_index=True)

    st.markdown("---")
    st.subheader("📦 Tables actuelles")
    df_state = query_df("""
        SELECT section,
               COUNT(*) AS n_institutions,
               SUM(n_manquants) AS total_manquants
        FROM relances
        GROUP BY section
        ORDER BY section
    """)
    if not df_state.empty:
        st.dataframe(df_state, use_container_width=True, hide_index=True)
    else:
        st.info("Aucune relance importée.")

# ============ ASSIGNATIONS ============
with tab_assign:
    st.subheader("Assignations agent → institutions")
    st.caption(
        "Sélectionne un agent et coche les institutions à lui attribuer pour "
        "chaque section. Les agents ne verront QUE les institutions qui leur "
        "sont assignées."
    )

    agents = list_agents()
    if not agents:
        st.warning("Aucun agent défini dans secrets.toml.")
        st.stop()

    agent_sel = st.selectbox("👤 Agent", agents)

    df_relances = query_df("""
        SELECT section, interview_key, type_institution,
               nom_institution, sigle, n_manquants
        FROM relances
        ORDER BY section, type_institution, nom_institution
    """)
    if df_relances.empty:
        st.info("Importer d'abord les Relances dans l'onglet précédent.")
        st.stop()

    df_existing = query_df(
        "SELECT section, interview_key FROM assignations WHERE agent = %s",
        (agent_sel,),
    )
    set_existing = set(zip(
        df_existing.get("section", []),
        df_existing.get("interview_key", []),
    ))

    section_sel = st.selectbox(
        "📁 Section à éditer", sorted(df_relances["section"].unique()),
        format_func=lambda s: f"Section {s}",
    )
    df_sec = df_relances[df_relances["section"] == section_sel].copy()
    df_sec["assigned"] = df_sec["interview_key"].apply(
        lambda k: (section_sel, k) in set_existing
    )

    edited = st.data_editor(
        df_sec[["assigned", "interview_key", "nom_institution",
                "sigle", "type_institution", "n_manquants"]],
        column_config={
            "assigned": st.column_config.CheckboxColumn(
                "Assigné", default=False),
            "interview_key": "Clé enquête",
            "nom_institution": "Institution",
            "sigle": "Sigle",
            "type_institution": "Type",
            "n_manquants": st.column_config.NumberColumn("Manq.", format="%d"),
        },
        disabled=["interview_key", "nom_institution", "sigle",
                  "type_institution", "n_manquants"],
        hide_index=True, use_container_width=True,
        height=500, key=f"editor_{agent_sel}_{section_sel}",
    )

    if st.button("💾 Sauvegarder les assignations de cette section",
                 type="primary", use_container_width=True):
        execute(
            "DELETE FROM assignations WHERE agent = %s AND section = %s",
            (agent_sel, section_sel),
        )
        new_rows = [
            (agent_sel, section_sel, k)
            for k, a in zip(edited["interview_key"], edited["assigned"]) if a
        ]
        if new_rows:
            executemany(
                "INSERT INTO assignations (agent, section, interview_key) "
                "VALUES (%s, %s, %s) ON CONFLICT DO NOTHING",
                new_rows,
            )
        st.success(f"✅ {len(new_rows)} institution(s) assignée(s) à `{agent_sel}` "
                   f"pour la Section {section_sel}.")
        st.rerun()

    # Récap par agent
    st.markdown("---")
    st.subheader("📊 Récap par agent")
    df_recap = query_df("""
        SELECT agent, section, COUNT(*) AS n_inst
        FROM assignations
        GROUP BY agent, section
        ORDER BY agent, section
    """)
    if not df_recap.empty:
        pv = df_recap.pivot(index="agent", columns="section",
                            values="n_inst").fillna(0).astype(int)
        st.dataframe(pv, use_container_width=True)
    else:
        st.info("Aucune assignation enregistrée.")

# ============ MAINTENANCE ============
with tab_reset:
    st.subheader("🧹 Maintenance / Reset")
    st.warning("⚠️ Ces actions sont **irréversibles**.")

    c1, c2 = st.columns(2)
    with c1:
        confirm_s = st.checkbox(
            "Je confirme la suppression irréversible **des saisies**",
            key="confirm_saisies",
        )
        if st.button("🗑️ Vider TOUTES les saisies",
                     type="secondary", use_container_width=True,
                     disabled=not confirm_s):
            n = execute("DELETE FROM saisies")
            st.success(f"{n} saisie(s) supprimée(s).")
    with c2:
        confirm_a = st.checkbox(
            "Je confirme la suppression irréversible **des assignations**",
            key="confirm_assigns",
        )
        if st.button("🗑️ Vider TOUTES les assignations",
                     type="secondary", use_container_width=True,
                     disabled=not confirm_a):
            n = execute("DELETE FROM assignations")
            st.success(f"{n} assignation(s) supprimée(s).")

    st.markdown("---")
    st.subheader("📜 Journal d'événements (50 derniers)")
    df_log = query_df("""
        SELECT created_at, user_login, action, payload
        FROM event_log
        ORDER BY created_at DESC LIMIT 50
    """)
    if not df_log.empty:
        st.dataframe(df_log, use_container_width=True, hide_index=True)
