import argparse
import getpass
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


class ServerError(Exception):
    pass


class Server:
    def __init__(self, url, secret_key):
        self.url = url.rstrip("/")
        self.headers = {
            "apikey": secret_key,
            "Authorization": f"Bearer {secret_key}",
            "Content-Type": "application/json",
        }

    def call(self, method, path, body=None, prefer=None):
        headers = dict(self.headers)
        if prefer:
            headers["Prefer"] = prefer
        request = urllib.request.Request(
            self.url + path,
            data=None if body is None else json.dumps(body).encode(),
            headers=headers,
            method=method,
        )
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                text = response.read().decode()
        except urllib.error.HTTPError as error:
            raise ServerError(f"HTTP {error.code}: {error.read().decode()}") from error
        except OSError as error:
            raise ServerError(str(error)) from error
        return json.loads(text) if text else None


def list_address(server, email):
    return bool(
        server.call(
            "POST",
            "/rest/v1/users?on_conflict=email",
            {"email": email},
            prefer="resolution=ignore-duplicates,return=representation",
        )
    )


def unlist_address(server, email):
    query = urllib.parse.urlencode({"email": f"eq.{email}", "user_id": "is.null"})
    server.call("DELETE", f"/rest/v1/users?{query}")


def save_account(server, email, password, user_id=None):
    added = list_address(server, email)
    account = {"email": email, "password": password, "email_confirm": True}
    try:
        if user_id:
            path = f"/auth/v1/admin/users/{urllib.parse.quote(user_id, safe='')}"
            return server.call("PUT", path, account)["id"]
        return server.call("POST", "/auth/v1/admin/users", account)["id"]
    except ServerError:
        if added:
            unlist_address(server, email)
        raise


def project_url():
    if os.environ.get("SUPABASE_URL"):
        return os.environ["SUPABASE_URL"]
    env = Path(__file__).resolve().parent.parent / ".env"
    for line in env.read_text().splitlines() if env.exists() else []:
        name, _, value = line.partition("=")
        if name.strip() == "SUPABASE_URL":
            return value.strip().strip("\"'")
    sys.exit("Set SUPABASE_URL or add it to .env.")


def main():
    parser = argparse.ArgumentParser(
        description="Add a Linguo account. No email is sent."
    )
    parser.add_argument("email")
    parser.add_argument(
        "--user",
        metavar="ID",
        help="give an existing user, such as a guest, this email and a new "
        "password, keeping their data",
    )
    options = parser.parse_args()
    url = project_url()
    secret_key = os.environ.get("SUPABASE_SECRET_KEY") or getpass.getpass(
        "Supabase secret key: "
    )
    password = getpass.getpass("Password for the account: ")
    if password != getpass.getpass("Repeat the password: "):
        sys.exit("The passwords differ.")
    email = options.email.strip().lower()
    try:
        user_id = save_account(Server(url, secret_key), email, password, options.user)
    except ServerError as error:
        sys.exit(f"The account was not saved. {error}")
    print(f"{email} can sign in (user {user_id}).")


if __name__ == "__main__":
    main()
