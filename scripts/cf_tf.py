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
CF_TF_TOKEN_REF=<op ref> overrides the Cloudflare token, for `plan` only.
CF_TF_MINTER_REF=<op ref> replaces T1 for the credentials state, for any command
(the interim minter until T1 exists; unset it to swap to T1). The token reaches
the provider only as CLOUDFLARE_API_TOKEN in the process env, never in config
or state.
"""

import asyncio
import os
import shutil
import sys
from pathlib import Path

from onepassword import Client

STATE_KEY_REF = "op://Hermes/terraform state key cloudflare/password"
T1_REF = "op://Hermes/cloudflare terraform-cf-credentials/credential"
T2_REF = "op://Hermes/cloudflare-tf terraform-cf-resources/password"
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
        env["CLOUDFLARE_API_TOKEN"] = values[1]
    else:
        env.pop("CLOUDFLARE_API_TOKEN", None)

    terraform = shutil.which("terraform") or sys.exit("terraform not on PATH")
    os.execve(terraform, ["terraform", f"-chdir={state_dir}", *tf_args], env)


if __name__ == "__main__":
    main()
