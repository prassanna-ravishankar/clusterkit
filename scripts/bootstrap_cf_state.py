# /// script
# requires-python = ">=3.11"
# dependencies = ["google-cloud-storage>=2.18", "onepassword-sdk>=0.3"]
# ///
"""Bootstrap the encrypted state bucket for Cloudflare Terraform states.

Idempotent. Run once before `terraform init` in terraform/cloudflare/* or
terraform/projects/*/cloudflare:

    OP_SERVICE_ACCOUNT_TOKEN=... uv run scripts/bootstrap_cf_state.py

1. Ensures the customer-supplied encryption key (CSEK) exists in 1Password
   Hermes and reads back byte-identical. Created once, never regenerated:
   losing it makes the state unreadable.
2. Ensures bucket gs://tf-state-<project>-cf: uniform access, public access
   prevention enforced, versioning, noncurrent-version cleanup, and only
   project owners on the bucket IAM (no legacy viewer/editor bindings).
3. Round-trips a probe object with the key and checks that a read without the
   key is refused, then purges the probe.

Never prints the key. Uses application default credentials for GCS.
"""

import asyncio
import base64
import os
import secrets
import sys

from google.api_core import exceptions as gexc
from google.cloud import storage
from onepassword import Client, ItemCategory, ItemCreateParams, ItemField, ItemFieldType

PROJECT_ID = os.environ.get("PROJECT_ID", "baldmaninc")
BUCKET = f"tf-state-{PROJECT_ID}-cf"
LOCATION = os.environ.get("REGION", "us-central1")
VAULT = "Hermes"
KEY_TITLE = "terraform state key cloudflare"
KEY_REF = f"op://{VAULT}/{KEY_TITLE}/password"
PROBE = "_bootstrap/csek-probe"


async def ensure_key() -> bytes:
    op = await Client.authenticate(
        auth=os.environ["OP_SERVICE_ACCOUNT_TOKEN"],
        integration_name="clusterkit-cf-state",
        integration_version="1.0",
    )
    vault = next(v for v in await op.vaults.list() if v.title == VAULT)
    existing = [i for i in await op.items.list(vault.id) if i.title == KEY_TITLE]
    if len(existing) > 1:
        sys.exit(f"refusing: {len(existing)} items titled {KEY_TITLE!r} in {VAULT}")

    generated = None
    if existing:
        print(f"key: found existing item {existing[0].id}")
    else:
        generated = base64.b64encode(secrets.token_bytes(32)).decode()
        item = await op.items.create(
            ItemCreateParams(
                category=ItemCategory.PASSWORD,
                vault_id=vault.id,
                title=KEY_TITLE,
                fields=[
                    ItemField(id="password", title="password", field_type=ItemFieldType.CONCEALED, value=generated)
                ],
                notes=(
                    f"AES-256 customer-supplied encryption key for gs://{BUCKET} "
                    "(Terraform gcs backend encryption_key). Loss = state unreadable. "
                    "Created by clusterkit scripts/bootstrap_cf_state.py."
                ),
                tags=["terraform", "cloudflare", "clusterkit"],
            )
        )
        print(f"key: created item {item.id}")

    read_back = await op.secrets.resolve(KEY_REF)
    if generated is not None and read_back != generated:
        sys.exit("key: read-back differs from the generated value; not using it")
    raw = base64.b64decode(read_back, validate=True)
    if len(raw) != 32:
        sys.exit(f"key: decodes to {len(raw)} bytes, expected 32")
    print("key: read back via SDK, 32 bytes, OK")
    return raw


def ensure_bucket(client: storage.Client) -> storage.Bucket:
    try:
        bucket = client.get_bucket(BUCKET)
        print(f"bucket: gs://{BUCKET} exists")
    except gexc.NotFound:
        bucket = client.bucket(BUCKET)
        bucket.iam_configuration.uniform_bucket_level_access_enabled = True
        bucket.iam_configuration.public_access_prevention = "enforced"
        bucket = client.create_bucket(bucket, location=LOCATION)
        print(f"bucket: created gs://{BUCKET} in {LOCATION}")

    bucket.versioning_enabled = True
    bucket.iam_configuration.uniform_bucket_level_access_enabled = True
    bucket.iam_configuration.public_access_prevention = "enforced"
    bucket.clear_lifecycle_rules()
    bucket.add_lifecycle_delete_rule(days_since_noncurrent_time=30)
    bucket.add_lifecycle_delete_rule(number_of_newer_versions=10)
    bucket.patch()

    policy = bucket.get_iam_policy(requested_policy_version=3)
    # Strip project viewers/editors from every binding; keep project owners and
    # any explicit grant. Owners still need the legacy object binding to write.
    stripped = []
    for b in policy.bindings:
        members = {m for m in b["members"] if not m.startswith(("projectViewer:", "projectEditor:"))}
        if members:
            stripped.append({**b, "members": members})
    owner_roles = {"roles/storage.legacyBucketOwner", "roles/storage.legacyObjectOwner"}
    for role in owner_roles - {b["role"] for b in stripped}:
        stripped.append({"role": role, "members": {f"projectOwner:{PROJECT_ID}"}})
    if stripped != policy.bindings:
        policy.bindings = stripped
        bucket.set_iam_policy(policy)
    print("bucket: versioning, lifecycle, PAP enforced, IAM = project owners only")
    return bucket


def probe(bucket: storage.Bucket, key: bytes) -> None:
    payload = secrets.token_bytes(64)
    bucket.blob(PROBE, encryption_key=key).upload_from_string(payload)
    if bucket.blob(PROBE, encryption_key=key).download_as_bytes() != payload:
        sys.exit("probe: read-back with key differs")
    try:
        bucket.blob(PROBE).download_as_bytes()
        sys.exit("probe: object readable WITHOUT the key; CSEK not in effect")
    except gexc.BadRequest:
        pass
    for blob in bucket.list_blobs(prefix=PROBE, versions=True):
        blob.delete()
    print("probe: round-trip with key OK, read without key refused, probe purged")


def main() -> None:
    key = asyncio.run(ensure_key())
    client = storage.Client(project=PROJECT_ID)
    bucket = ensure_bucket(client)
    probe(bucket, key)


if __name__ == "__main__":
    main()
