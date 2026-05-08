"""Authentification simple via bcrypt + secrets Streamlit."""
from __future__ import annotations

import bcrypt
import streamlit as st


def get_users() -> dict:
    """Retourne les comptes définis dans secrets.toml."""
    if "users" not in st.secrets:
        st.error(
            "Configuration manquante : remplir `.streamlit/secrets.toml` "
            "avec les comptes utilisateurs (cf. `secrets.toml.example`)."
        )
        st.stop()
    return dict(st.secrets["users"])


def check_password(password: str, password_hash: str) -> bool:
    try:
        return bcrypt.checkpw(password.encode(), password_hash.encode())
    except Exception:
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
        login = st.text_input("Identifiant", autocomplete="username")
        password = st.text_input(
            "Mot de passe", type="password", autocomplete="current-password"
        )
        submit = st.form_submit_button("Se connecter", use_container_width=True)
    if not submit:
        return None
    users = get_users()
    if login not in users:
        st.error("Identifiant inconnu.")
        return None
    user = users[login]
    if not check_password(password, user.get("password_hash", "")):
        st.error("Mot de passe incorrect.")
        return None
    return {
        "login": login,
        "role": user.get("role", "agent"),
        "display_name": user.get("display_name", login),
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
        st.error(f"⛔ Accès réservé : {', '.join(allowed)}")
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
        if info.get("role") == "agent"
    ]
