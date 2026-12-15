# /// script
# requires-python = ">=3.11"
# dependencies = ["onepassword-sdk>=0.3"]
# ///
"""Run terraform in a Cloudflare state directory with credentials from 1Password.

    uv run scripts/cf_tf.py <state-dir> <terraform args...>
    uv run scripts/cf_tf.py terraform/cloudflare/credentials plan

Resolves, through the 1Password SDK (never the op CLI), and passes only to the
terraform process:
  GOOGLE_ENCRYPTION_KEY  CSEK for gs://tf-state-baldmaninc-cf (every state)
  CLOUDFLARE_API_TOKEN   T1 (minter) for terraform/cloudflare/credentials,
                         T2 (resource runner) for terraform/projects/*/cloudflare
OP_SERVICE_ACCOUNT_TOKEN must be set by the caller; the 1Password provider uses it.
`init`, `validate`, `fmt` and `version` skip the Cloudflare token. Prints no secrets.
Every command that uses a Cloudflare token first checks it with Cloudflare and
refuses if it is inactive or expires within 7 days (CF_TF_ALLOW_EXPIRING=1
overrides once).
CF_TF_TOKEN_REF=<op ref> overrides the Cloudflare token, for `plan` only.
T1 (op://Hermes/cloudflare terraform-minter, made in the dashboard) must be
account-owned with Account API Tokens Write (Tokens Read and Account Settings
Read also allowed) on this account only, and expire by 2027-06-30; the wrapper
refuses it otherwise. T1 expires 2027-03-14, before the tokens it mints
rotate (from 2027-03-11): replace T1 in early March, then apply (see CLAUDE.md).
CF_TF_MINTER_REF=<op ref> replaces T1 for the credentials state, for any command
(break-glass only). The token reaches the provider only as CLOUDFLARE_API_TOKEN
in the process env, never in config or state.
"""

import asyncio
import json
import os
import shutil
import sys
import urllib.error
import urllib.request
from datetime import UTC, datetime
from pathlib import Path

from onepassword import Client

STATE_KEY_REF = "op://Hermes/terraform state key cloudflare/password"
T1_REF = "op://Hermes/cloudflare terraform-minter/credential"
# T1 is made by hand in the dashboard, so its scope is checked on every use:
# account-owned, on this account only, API Tokens Write and nothing beyond
# T1_ALLOWED, expiry by T1_LATEST_EXPIRY.
T1_REQUIRED = {"Account API Tokens Write"}
T1_ALLOWED = T1_REQUIRED | {"Account API Tokens Read", "Account Settings Read"}
T1_LATEST_EXPIRY = "2027-06-30"
T2_REF = "op://Hermes/cloudflare-tf terraform-cf-resources/password"
ACCOUNT_ID = "44de3741e899093fa63d8486dd17bf6d"
MIN_DAYS_LEFT = 7
NO_CF_TOKEN = {"init", "validate", "fmt", "version", "providers"}


def token_ref(state_dir: Path) -> str:
    parts = state_dir.resolve().parts
    if parts[-2:] == ("cloudflare", "credentials"):
        minter = os.environ.get("CF_TF_MINTER_REF")
        if minter:
            print(f"cf_tf: minter token from {minter}", file=sys.stderr)
        return minter or T1_REF
    if parts[-1] == "cloudflare" and "projects" in parts:
        return T2_REF
    sys.exit(f"{state_dir} is not a Cloudflare state directory")


def verify(token: str) -> dict | None:
    """Token details from Cloudflare (user- or account-owned), or None."""
    for path in ("user/tokens/verify", f"accounts/{ACCOUNT_ID}/tokens/verify"):
        req = urllib.request.Request(
            f"https://api.cloudflare.com/client/v4/{path}",
            headers={"Authorization": f"Bearer {token}"},
        )
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)["result"]
        except urllib.error.HTTPError:
            continue
    return None


def check_t1_scope(token: str) -> None:
    """Refuse T1 unless it is account-owned, holds T1_REQUIRED and nothing beyond T1_ALLOWED."""
    api = f"https://api.cloudflare.com/client/v4/accounts/{ACCOUNT_ID}/tokens"

    def get(url: str) -> dict:
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {token}"})
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)["result"]
        except urllib.error.HTTPError as e:
            sys.exit(
                f"cf_tf: REFUSING T1: {url.rsplit('/', 1)[-1]} returned {e.code} (not an account token, or cannot read tokens)"
            )

    me = get(f"{api}/verify")
    details = get(f"{api}/{me['id']}")
    problems = []
    groups = set()
    for pol in details["policies"]:
        groups |= {g["name"] for g in pol["permission_groups"]}
        if pol["effect"] != "allow" or pol["resources"] != {
            f"com.cloudflare.api.account.{ACCOUNT_ID}": "*"
        }:
            problems.append(
                f"policy beyond this account: {pol['effect']} {pol['resources']}"
            )
    if missing := T1_REQUIRED - groups:
        problems.append(f"missing {sorted(missing)}")
    if extra := groups - T1_ALLOWED:
        problems.append(f"beyond T1 scope: {sorted(extra)}")
    expires = (details.get("expires_on") or "")[:10]
    if not expires or expires > T1_LATEST_EXPIRY:
        problems.append(f"expiry {expires or 'none'} is later than {T1_LATEST_EXPIRY}")
    if problems:
        sys.exit("cf_tf: REFUSING T1 (" + details["name"] + "): " + "; ".join(problems))
    print(
        f"cf_tf: T1 scope ok ({details['name']}, account-owned, expires {expires})",
        file=sys.stderr,
    )


def check_expiry(token: str, ref: str) -> None:
    """Refuse to run on a token that is invalid or expires within MIN_DAYS_LEFT."""
    info = verify(token)
    if not info or info.get("status") != "active":
        sys.exit(
            f"cf_tf: token from {ref} is not active ({info and info.get('status')})"
        )
    if not info.get("expires_on"):
        return
    expires = datetime.fromisoformat(info["expires_on"])
    days = (expires - datetime.now(UTC)).total_seconds() / 86400
    msg = f"token from {ref} expires {info['expires_on']} ({days:.1f} days)"
    if days <= MIN_DAYS_LEFT and not os.environ.get("CF_TF_ALLOW_EXPIRING"):
        sys.exit(
            f"cf_tf: REFUSING: {msg}, within {MIN_DAYS_LEFT} days. Rotate or replace "
            "it (credentials state: T1 or CF_TF_MINTER_REF; projects: apply the "
            "credentials state to rotate T2). CF_TF_ALLOW_EXPIRING=1 overrides once."
        )
    print(f"cf_tf: {msg}", file=sys.stderr)


async def resolve(refs: list[str]) -> list[str]:
    op = await Client.authenticate(
        auth=os.environ["OP_SERVICE_ACCOUNT_TOKEN"],
        integration_name="clusterkit-cf-tf",
        integration_version="1.0",
    )
    return [await op.secrets.resolve(r) for r in refs]


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    state_dir, tf_args = Path(sys.argv[1]), sys.argv[2:]
    ref = token_ref(state_dir)
    need_cf = tf_args[0] not in NO_CF_TOKEN

    # CF_TF_TOKEN_REF swaps the Cloudflare token for read-only planning (for
    # example before T1 exists). Refused for anything but plan.
    override = os.environ.get("CF_TF_TOKEN_REF")
    if override:
        if tf_args[0] != "plan":
            sys.exit("CF_TF_TOKEN_REF is allowed with plan only")
        print(f"cf_tf: plan with token from {override}", file=sys.stderr)
        ref = override

    values = asyncio.run(resolve([STATE_KEY_REF] + ([ref] if need_cf else [])))
    env = dict(os.environ, GOOGLE_ENCRYPTION_KEY=values[0])
    if need_cf:
        check_expiry(values[1], ref)
        if ref == T1_REF:
            check_t1_scope(values[1])
        env["CLOUDFLARE_API_TOKEN"] = values[1]
    else:
        env.pop("CLOUDFLARE_API_TOKEN", None)

    terraform = shutil.which("terraform") or sys.exit("terraform not on PATH")
    os.execve(terraform, ["terraform", f"-chdir={state_dir}", *tf_args], env)


if __name__ == "__main__":
    main()
