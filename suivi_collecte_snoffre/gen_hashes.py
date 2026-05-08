# -*- coding: utf-8 -*-
"""Genere les hash bcrypt pour les 8 comptes du suivi collecte.

Usage : env/Scripts/python suivi_collecte_snoffre/gen_hashes.py
"""
import bcrypt

CREDENTIALS = [
    # (login, mot_de_passe, role, display_name)
    ("mama_diop",  "ryoikitenkai78", "admin",  "Mama Diop (Admin)"),
    ("gdi",        "Passer1234",     "viewer", "GDI (Lecture seule)"),
    ("pape_mar",   "PapeMar2026!",   "agent",  "Pape Mar"),
    ("cheikhouna", "Cheikhouna2026!","agent",  "Cheikhouna"),
    ("tedy",       "Tedy2026!",      "agent",  "Tedy"),
    ("ndey_dome",  "NdeyDome2026!",  "agent",  "Ndey Dome"),
    ("betty",      "Betty2026!",     "agent",  "Betty"),
    ("ngone",      "Ngone2026!",     "agent",  "Ngone"),
]


def main() -> None:
    print("# ====== A coller dans Streamlit Cloud > Settings > Secrets ======\n")
    print('DATABASE_URL = "postgresql://neondb_owner:VOTRE_MOT_DE_PASSE@ep-snowy-surf-alwle36k-pooler.c-3.eu-central-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require"')
    print()
    for login, pwd, role, display in CREDENTIALS:
        h = bcrypt.hashpw(pwd.encode(), bcrypt.gensalt()).decode()
        print(f"[users.{login}]")
        print(f'password_hash = "{h}"')
        print(f'role = "{role}"')
        print(f'display_name = "{display}"')
        print()
    print("# ====== Mots de passe en clair (a communiquer aux utilisateurs) ======")
    for login, pwd, role, _ in CREDENTIALS:
        print(f"  {login:12s} ({role:6s}) : {pwd}")


if __name__ == "__main__":
    main()
