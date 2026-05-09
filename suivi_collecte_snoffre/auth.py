"""Authentification simple via bcrypt + secrets Streamlit."""
from __future__ import annotations

import bcrypt
import streamlit as st


def _show_secrets_help_and_stop() -> None:
    """Affiche un guide clair quand les secrets sont manquants/cassés."""
    st.error("⛔ Configuration des comptes utilisateurs introuvable")
    st.markdown(
        """
### Comment corriger ça

**Si vous êtes sur Streamlit Cloud** (URL `*.streamlit.app`) :

1. Aller sur [share.streamlit.io](https://share.streamlit.io) → cliquer sur cette app.
2. En haut à droite, **`⋮` → Settings → Secrets**.
3. Coller exactement ce format (avec vos vraies valeurs) :

```toml
DATABASE_URL = "postgresql://neondb_owner:VOTRE_MDP@ep-xxx.eu-central-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require"

[users.mama_diop]
password_hash = "$2b$12$..."
role = "admin"
display_name = "Mama Diop (Admin)"

[users.gdi]
password_hash = "$2b$12$..."
role = "viewer"
display_name = "GDI (Lecture seule)"

# ... + 6 enquêteurs ...
```

4. **Save** → l'app redémarre automatiquement (~1 min).

**Si vous êtes en local** :
1. `copy .streamlit\\secrets.toml.example .streamlit\\secrets.toml`
2. Éditer `.streamlit/secrets.toml` avec les vraies valeurs.
3. Relancer `streamlit run app.py`.
        """
    )

    # Diagnostic : afficher les clés trouvées (sans valeurs)
    try:
        keys = list(st.secrets.keys())
    except Exception as exc:
        keys = []
        st.warning(f"Lecture des secrets impossible : {exc}")

    if keys:
        with st.expander("🔍 Diagnostic — clés trouvées dans les secrets"):
            st.write(keys)
            st.caption(
                "Pour que l'app marche, il faut au minimum les clés "
                "`DATABASE_URL` et `users` (ou des sections `[users.xxx]`)."
            )
    else:
        st.info(
            "Aucune clé n'a été trouvée dans `st.secrets`. "
            "Cela signifie que les secrets ne sont **pas du tout** configurés."
        )
    st.stop()


def get_users() -> dict:
    """Retourne les comptes définis dans secrets.toml.

    Tolère plusieurs formes :
      - sections `[users.LOGIN]` -> st.secrets["users"][LOGIN]
      - section unique `[users]` avec sous-tables
    """
    try:
        # Cas standard : sections [users.xxx]
        if "users" in st.secrets:
            raw = st.secrets["users"]
            # raw peut être un AttrDict / Section object ; on convertit en dict
            users: dict = {}
            for login, info in raw.items():
                if hasattr(info, "items"):
                    users[login] = {k: v for k, v in info.items()}
                else:
                    users[login] = info
            if users:
                return users
    except Exception as exc:
        st.warning(f"Erreur de lecture de la section [users] : {exc}")

    # Aucun utilisateur trouvé -> guide
    _show_secrets_help_and_stop()
    return {}  # unreachable mais pour le typage


def check_password(password: str, password_hash: str) -> bool:
    if not password_hash:
        return False
    try:
        return bcrypt.checkpw(password.encode("utf-8"),
                              password_hash.encode("utf-8"))
    except (ValueError, TypeError):
        return False


def login_form() -> dict | None:
    """Affiche un formulaire de login. Retourne le dict user ou None."""
    st.markdown(
        "<h2 style='text-align:center;color:#1F4E79;'>"
        "📋 Suivi Collecte SN-Offre"
        "</h2>",
        unsafe_allow_html=True,
    )
    with st.form("login_form"):
        login = st.text_input("Identifiant", autocomplete="username").strip()
        password = st.text_input(
            "Mot de passe", type="password", autocomplete="current-password"
        )
        submit = st.form_submit_button("Se connecter", use_container_width=True)
    if not submit:
        return None
    users = get_users()  # peut stopper si config absente
    if login not in users:
        st.error("Identifiant inconnu.")
        return None
    user = users[login]
    pwd_hash = user.get("password_hash", "") if hasattr(user, "get") else ""
    if not check_password(password, pwd_hash):
        st.error("Mot de passe incorrect.")
        return None
    return {
        "login": login,
        "role": (user.get("role", "agent") if hasattr(user, "get") else "agent"),
        "display_name": (user.get("display_name", login)
                         if hasattr(user, "get") else login),
    }


def require_auth() -> dict:
    """À appeler en début de chaque page. Bloque si non connecté."""
    if "user" not in st.session_state:
        user = login_form()
        if user:
            st.session_state["user"] = user
            st.rerun()
        st.stop()
    return st.session_state["user"]


def require_role(role: str | list[str]) -> dict:
    """Garde-fou : restreint l'accès à un rôle."""
    user = require_auth()
    allowed = [role] if isinstance(role, str) else list(role)
    if user["role"] not in allowed:
        st.error(f"⛔ Accès réservé à : {', '.join(allowed)}")
        st.info(f"Votre rôle actuel : `{user['role']}`")
        st.stop()
    return user


def logout_button() -> None:
    """Bouton déconnexion à mettre dans la sidebar."""
    if st.sidebar.button("🚪 Déconnexion", use_container_width=True):
        st.session_state.pop("user", None)
        st.rerun()


def list_agents() -> list[str]:
    """Retourne la liste des logins ayant le rôle 'agent'."""
    return [
        login for login, info in get_users().items()
        if (info.get("role") if hasattr(info, "get") else None) == "agent"
    ]
