"""Page Saisie — l'agent renseigne les valeurs collectées."""
from __future__ import annotations

import streamlit as st

from auth import logout_button, require_auth
from db import (
    get_assigned_institutions, get_manquants, get_saisies,
    log_event, query_df, upsert_saisie,
)

st.set_page_config(page_title="Saisie", page_icon="📥", layout="centered")
user = require_auth()

st.sidebar.markdown(f"### 👋 {user['display_name']}")
st.sidebar.caption(f"Rôle : `{user['role']}`")
logout_button()

st.title("📥 Saisie quotidienne")

# L'admin peut saisir au nom d'un agent ; les agents sont restreints à leur login.
if user["role"] == "admin":
    from auth import list_agents
    agents = list_agents()
    selected_agent = st.selectbox(
        "👤 Saisie pour l'agent", agents,
        index=0 if agents else None,
        help="Admin : tu peux saisir au nom d'un agent."
    )
    if not selected_agent:
        st.warning("Aucun agent défini dans secrets.toml.")
        st.stop()
elif user["role"] == "viewer":
    st.warning("⛔ Compte en lecture seule. Va sur Dashboard ou Export.")
    st.stop()
else:
    selected_agent = user["login"]

st.caption(f"Agent actif : **{selected_agent}**")

# ===== Choix de l'institution =====
df_inst = get_assigned_institutions(selected_agent)
if df_inst.empty:
    st.info(
        f"Aucune institution n'est assignée à `{selected_agent}` pour le moment. "
        "L'admin doit faire les assignations dans **⚙️ Admin → Assignations**."
    )
    st.stop()

# Filtrer par section
sections_dispo = sorted(df_inst["section"].unique())
section_sel = st.selectbox("📁 Section", sections_dispo,
                           format_func=lambda s: f"Section {s}")
df_sec = df_inst[df_inst["section"] == section_sel].copy()
df_sec["label"] = df_sec.apply(
    lambda r: f"{r['nom_institution']} ({r['sigle']}) — "
              f"{r['type_institution']} — {r['n_manquants']} manq.",
    axis=1,
)

inst_label = st.selectbox("🏢 Institution", df_sec["label"].tolist())
ikey = df_sec.loc[df_sec["label"] == inst_label, "interview_key"].iloc[0]

st.markdown("---")
st.subheader(f"📋 Variables manquantes — {inst_label}")

# ===== Liste des manquants =====
df_manq = get_manquants(section_sel, ikey)
if df_manq.empty:
    st.success("✅ Aucune variable manquante pour cette institution.")
    st.stop()

# Récupérer saisies existantes
df_sai = get_saisies(selected_agent, section_sel, ikey)
sai_dict = {row["var_name"]: row for _, row in df_sai.iterrows()}

# Filtres rapides
c1, c2 = st.columns(2)
with c1:
    show_only_pending = st.checkbox("🔍 Masquer les variables déjà saisies",
                                     value=True)
with c2:
    page_size = st.selectbox("Vars par page", [10, 25, 50, 100], index=1)

if show_only_pending:
    df_manq = df_manq[~df_manq["var_name"].isin(sai_dict.keys())]

n_total = len(df_manq)
if n_total == 0:
    st.success(
        "✅ Toutes les variables ont déjà reçu une saisie pour cette institution. "
        "Décoche le filtre pour les voir / les modifier."
    )
    st.stop()

n_pages = (n_total - 1) // page_size + 1
page = st.number_input(f"Page (sur {n_pages})", min_value=1, max_value=n_pages,
                       value=1, step=1)
df_page = df_manq.iloc[(page - 1) * page_size: page * page_size]

st.caption(f"Affichage de {len(df_page)} sur {n_total} variables manquantes.")

# ===== Formulaire de saisie =====
STATUTS = {
    "obtenu": "✅ Obtenu",
    "partiel": "🟡 Partiel",
    "refus": "❌ Refus",
    "en_cours": "🕒 En cours",
    "na": "⚪ Sans objet",
}

with st.form("saisie_form", clear_on_submit=False):
    saisies_cumul: list[dict] = []
    for _, r in df_page.iterrows():
        var_name = r["var_name"]
        var_label = r["var_label"] or var_name
        prev = sai_dict.get(var_name)

        with st.container(border=True):
            st.markdown(f"**`{var_name}`** — {var_label}")
            cA, cB = st.columns([1, 1])
            with cA:
                # index defensif : si statut precedent invalide -> "en_cours"
                default_idx = 3  # en_cours
                if prev is not None:
                    try:
                        default_idx = list(STATUTS.keys()).index(prev["statut"])
                    except (ValueError, KeyError, TypeError):
                        default_idx = 3
                statut = st.selectbox(
                    "Statut",
                    list(STATUTS.keys()),
                    index=default_idx,
                    format_func=lambda s: STATUTS[s],
                    key=f"st_{var_name}",
                )
            with cB:
                valeur = st.text_input(
                    "Valeur obtenue",
                    value=prev["valeur_obtenue"] if prev is not None else "",
                    key=f"v_{var_name}",
                    placeholder="Saisir la valeur exacte…",
                )
            commentaire = st.text_input(
                "Commentaire (optionnel)",
                value=(prev["commentaire"] or "") if prev is not None else "",
                key=f"c_{var_name}",
                placeholder="Refus / source / contexte…",
            )
            saisies_cumul.append({
                "var_name": var_name,
                "statut": statut,
                "valeur_obtenue": valeur,
                "commentaire": commentaire,
            })

    submit = st.form_submit_button(
        "💾 Sauvegarder cette page",
        use_container_width=True, type="primary",
    )

if submit:
    n_saved = 0
    for s in saisies_cumul:
        # Ne pas écraser par "en_cours" sauf si on change explicitement
        if (s["statut"] == "en_cours"
                and not s["valeur_obtenue"]
                and not s["commentaire"]
                and s["var_name"] not in sai_dict):
            continue
        upsert_saisie(
            agent=selected_agent,
            section=section_sel,
            interview_key=ikey,
            var_name=s["var_name"],
            statut=s["statut"],
            valeur_obtenue=(s["valeur_obtenue"] or None),
            commentaire=(s["commentaire"] or None),
        )
        n_saved += 1
    log_event(user["login"], "saisie_page", {
        "agent": selected_agent, "section": section_sel,
        "interview_key": ikey, "n_saved": n_saved,
    })
    st.success(f"✅ {n_saved} ligne(s) enregistrée(s).")
    st.balloons()
