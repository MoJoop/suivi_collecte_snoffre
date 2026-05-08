# Suivi Collecte SN-Offre

Plateforme web multi-utilisateurs pour le suivi journalier des relances
terrain dans le cadre de l'**étude BCEAO sur l'offre de services
financiers UEMOA — Sénégal**.

## ✨ Fonctionnalités

- **6 enquêteurs** (`pape_mar`, `cheikhouna`, `tedy`, `ndey_dome`, `betty`, `ngone`) saisissent depuis tablette / téléphone les valeurs collectées sur le terrain.
- **1 admin** (`mama_diop`) charge les fichiers `Relance_*.xlsx`, attribue les institutions par agent, gère la maintenance.
- **1 viewer** (`gdi`) consulte les dashboards en lecture seule.
- **Saisie de la valeur réelle** de chaque variable manquante → alimente directement le pipeline d'apurement (`tools/corrections.csv`).
- **Tableau de bord live** : KPIs globaux, progression par section, par agent, heatmap, séries journalières.
- **Export CSV / Excel** ré-injectable dans le pipeline Stata.

## 🏗️ Architecture

```
suivi_collecte_snoffre/
├── app.py                    # Page d'accueil + login
├── auth.py                   # Authentification bcrypt
├── db.py                     # Couche Postgres (psycopg 3)
├── data_loader.py            # Import des Relance_*.xlsx
├── schema.sql                # DDL Postgres (à exécuter une fois)
├── requirements.txt
├── .streamlit/
│   ├── config.toml           # Thème
│   └── secrets.toml.example  # Modèle (à compléter)
└── pages/
    ├── 1_📥_Saisie.py        # Saisie agent
    ├── 2_📊_Dashboard.py     # Dashboard
    ├── 3_⬇️_Export.py        # Export CSV / XLSX
    └── 4_⚙️_Admin.py         # Admin (import + assignations)
```

## 🚀 Déploiement (10 minutes)

### 1. Backend Postgres — Supabase (gratuit, 500 Mo)

1. Aller sur [supabase.com](https://supabase.com), créer un projet (région Europe).
2. Dans **SQL Editor** → coller le contenu de `schema.sql` → Run.
3. Dans **Settings → Database** → copier la `Connection string` (URI).

### 2. Génération des hash de mots de passe

```bash
python -c "import bcrypt; print(bcrypt.hashpw(b'ryoikitenkai78', bcrypt.gensalt()).decode())"
python -c "import bcrypt; print(bcrypt.hashpw(b'Passer1234', bcrypt.gensalt()).decode())"
# (et un mot de passe par enquêteur — tu choisis)
```

### 3. Déploiement Streamlit Cloud

1. Pousser ce dossier vers le repo GitHub :

```bash
cd d:/gdi_traitement__/suivi_collecte_snoffre
git init
git add .
git commit -m "MVP — saisie + dashboard + export"
git remote add origin https://github.com/MoJoop/suivi_collecte_snoffre.git
git branch -M main
git push -u origin main
```

2. Aller sur [share.streamlit.io](https://share.streamlit.io) → **New app** → choisir le repo, branche `main`, fichier principal `app.py`.

3. Dans **Settings → Secrets**, coller le contenu de `secrets.toml.example`
   en remplaçant :
   - `DATABASE_URL` par l'URI Supabase de l'étape 1
   - chaque `password_hash` par les hash bcrypt générés à l'étape 2

4. Cliquer **Deploy** — l'URL est `https://<nom-de-l-app>.streamlit.app`.

### 4. Premier import (admin)

1. Se connecter avec `mama_diop`.
2. Aller dans **⚙️ Admin → Import Relances**.
3. Glisser-déposer les 9 fichiers `Outputs/Relance_*.xlsx` du repo
   `gdi_traitement__`.
4. Aller dans **Assignations** → pour chaque agent et chaque section,
   cocher les institutions à attribuer.

### 5. Les agents se connectent

- Lien envoyé par l'admin : `https://<nom-de-l-app>.streamlit.app`.
- Chacun avec son login + mot de passe.
- L'écran principal **📥 Saisie** affiche directement leurs institutions
  attribuées.

## 🔁 Workflow quotidien

```
Matin       → Agents consultent leur liste d'institutions
              dans 📥 Saisie sur leur tablette
              
Journée     → Pour chaque institution visitée :
              - sélectionner l'institution
              - cocher chaque variable obtenue (✅ / 🟡 / ❌ / 🕒)
              - saisir la valeur exacte si "obtenu"
              - sauvegarder

Soir/Week   → Coordinateur (admin / viewer) consulte
              📊 Dashboard pour suivi de l'équipe
              
Périodique  → Admin va dans ⬇️ Export pour télécharger
              corrections_<date>.csv → ré-injection dans
              le pipeline d'apurement (tools/apply_corrections.py)
```

## 🔒 Rôles

| Login | Rôle | Capacités |
|---|---|---|
| `mama_diop` | `admin` | Tout (import, assignations, saisie au nom d'un agent, reset) |
| `gdi` | `viewer` | Dashboard + Export uniquement |
| `pape_mar`, `cheikhouna`, `tedy`, `ndey_dome`, `betty`, `ngone` | `agent` | Saisie sur leurs institutions assignées + Dashboard |

## 🧪 Test local

```bash
cd suivi_collecte_snoffre
python -m venv venv
venv\Scripts\activate  # Windows
pip install -r requirements.txt
copy .streamlit\secrets.toml.example .streamlit\secrets.toml
# éditer .streamlit/secrets.toml avec tes hash + DATABASE_URL
streamlit run app.py
```

L'app est sur http://localhost:8501.

## 📦 Stack technique

- **UI** : Streamlit 1.32+
- **DB** : PostgreSQL (Supabase) via psycopg 3
- **Auth** : bcrypt + Streamlit secrets
- **Charts** : Plotly Express
- **Excel I/O** : openpyxl + pandas

## 📞 Support

Pour problème, ouvrir une issue sur le repo ou contacter l'auteur de l'étude.
