"""Page Export — téléchargement CSV (compatible pipeline d'apurement)."""
from __future__ import annotations

from io import BytesIO
from datetime import datetime

import pandas as pd
import streamlit as st

from auth import logout_button, require_auth
from db import export_corrections, query_df

st.set_page_config(page_title="Export", page_icon="⬇️", layout="centered")
user = require_auth()

st.sidebar.markdown(f"### 👋 {user['display_name']}")
st.sidebar.caption(f"Rôle : `{user['role']}`")
logout_button()

st.title("⬇️ Export des saisies")

st.markdown(
    "Les fichiers téléchargés ici sont **compatibles avec le pipeline "
    "d'apurement** (`tools/corrections.csv`). Ils peuvent être ré-injectés "
    "dans `do/comment_dta.do` puis `apply_corrections.py`."
)

st.markdown("---")

ts = datetime.now().strftime("%Y%m%d_%H%M%S")

# ---- 1. Export des saisies "obtenu" pour réinjection ----
st.subheader("📄 Saisies « Obtenu » avec valeurs")
df_corr = export_corrections()
if df_corr.empty:
    st.info("Aucune saisie « obtenu » avec valeur renseignée.")
else:
    st.success(f"{len(df_corr)} corrections prêtes à être ré-injectées.")
    st.dataframe(df_corr.head(20), use_container_width=True, hide_index=True)
    csv = df_corr.to_csv(index=False).encode("utf-8")
    st.download_button(
        f"⬇️ Télécharger corrections_{ts}.csv",
        data=csv,
        file_name=f"corrections_{ts}.csv",
        mime="text/csv",
        use_container_width=True,
    )

st.markdown("---")

# ---- 2. Export complet de toutes les saisies (audit) ----
st.subheader("🗂️ Export complet (audit)")
df_all = query_df("""
    SELECT s.saisie_id, s.agent, s.section, s.interview_key,
           r.nom_institution, r.sigle, r.type_institution,
           s.var_name, m.var_label,
           s.statut, s.valeur_obtenue, s.commentaire,
           s.created_at, s.updated_at
    FROM saisies s
    LEFT JOIN relances r USING (section, interview_key)
    LEFT JOIN manquants m USING (section, interview_key, var_name)
    ORDER BY s.updated_at DESC
""")
if df_all.empty:
    st.info("Aucune saisie en base.")
else:
    st.write(f"Total : **{len(df_all)} lignes**")
    csv_all = df_all.to_csv(index=False).encode("utf-8")
    st.download_button(
        f"⬇️ Télécharger saisies_full_{ts}.csv",
        data=csv_all,
        file_name=f"saisies_full_{ts}.csv",
        mime="text/csv",
        use_container_width=True,
    )

    # Export Excel multi-onglets
    buf = BytesIO()
    with pd.ExcelWriter(buf, engine="openpyxl") as w:
        df_all.to_excel(w, sheet_name="Saisies", index=False)
        if not df_corr.empty:
            df_corr.to_excel(w, sheet_name="Corrections_pretes", index=False)
        # Pivot par agent
        pv = (df_all.groupby(["agent", "statut"])
              .size().unstack(fill_value=0).reset_index())
        pv.to_excel(w, sheet_name="Par_agent", index=False)
    st.download_button(
        f"⬇️ Télécharger saisies_full_{ts}.xlsx",
        data=buf.getvalue(),
        file_name=f"saisies_full_{ts}.xlsx",
        mime="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        use_container_width=True,
    )

st.markdown("---")
st.caption(
    "💡 **Réinjection dans le pipeline d'apurement** : place le CSV dans "
    "`tools/corrections_terrain.csv` du repo principal, puis "
    "`python tools/apply_corrections.py --csv tools/corrections_terrain.csv "
    "--target-dir DonneesProvisoires_apuree/`."
)
