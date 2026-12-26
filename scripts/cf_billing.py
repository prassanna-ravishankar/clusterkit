# /// script
# requires-python = ">=3.11"
# dependencies = ["onepassword-sdk>=0.3", "httpx"]
# ///
"""Read account invoices, subscriptions and metered usage. No changes or raw exports."""

import argparse
import asyncio
import json
import os
import sys
from collections import defaultdict
from datetime import date
from decimal import Decimal

import httpx
from cf_tf import ACCOUNT_ID
from onepassword import Client

REF = "op://Hermes/cloudflare-tf billing-read/password"


def summarize(rows):
    # A default query can return multiple cycles. Never add cumulative columns
    # or mix currency, invoice totals and daily usage charges.
    costs = defaultdict(lambda: defaultdict(Decimal))
    ends = {}
    for row in rows:
        key = (row["BillingPeriodStart"], row["BillingCurrency"])
        ends[key] = max(ends.get(key, ""), row["ChargePeriodEnd"])
        value = Decimal(str(row["BilledCost"]))
        if not value.is_finite():
            raise ValueError("Invalid cost")
        costs[key][row["ServiceName"]] += value
    return [
        {
            "start": start,
            "end_exclusive": ends[start, currency],
            "currency": currency,
            "metered": str(sum(items.values())),
            "services": {k: str(v) for k, v in items.items() if v},
        }
        for (start, currency), items in sorted(costs.items())
    ]


def report(api, dates):
    def get(path, **params):
        response = api.get(path, params=params)
        if response.status_code != 200:
            sys.exit(f"{path} returned HTTP {response.status_code}")
        data = json.loads(response.content, parse_float=Decimal)
        if data.get("success") is not True or not isinstance(data.get("result"), list):
            sys.exit(f"{path} returned an invalid response")
        # Only invoice history is deliberately limited to the latest page.
        info = data.get("result_info") or {}
        if path != "billing/history" and (
            (info.get("total_pages") or 0) > 1
            or (info.get("total_count") or 0) > len(data["result"])
            or info.get("cursor")
            or (info.get("cursors") or {}).get("after")
            or "next" in response.links
        ):
            sys.exit(f"{path} returned partial data. Refusing to report a subtotal.")
        return data["result"]

    invoices = get("billing/history", per_page=50)
    plans = get("subscriptions")
    usage = get("billable-usage", **dates)
    if not usage:
        sys.exit("No usage rows. Include the billing cycle start in the date range.")
    return {
        "recent_invoices": [
            {
                k: row[k]
                for k in (
                    "occurred_at",
                    "currency",
                    "amount",
                    "amount_remaining",
                    "status",
                )
            }
            for row in invoices
            if row["type"] == "invoice"
        ][:6],
        "subscriptions": [
            {
                "name": p["rate_plan"]["public_name"],
                "frequency": p["frequency"],
                "price": p["price"],
                "currency": p["currency"],
                "state": p["state"],
            }
            for p in plans
        ],
        "metered_usage": summarize(usage),
    }


async def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--from", dest="start", type=date.fromisoformat)
    parser.add_argument("--to", dest="end", type=date.fromisoformat)
    args = parser.parse_args()
    dates = {}
    if args.start or args.end:
        if not args.start or not args.end or args.start >= args.end:
            parser.error("Provide --from and a later --to, both YYYY-MM-DD")
        dates = {"from": args.start.isoformat(), "to": args.end.isoformat()}
    client = await Client.authenticate(
        auth=os.environ["OP_SERVICE_ACCOUNT_TOKEN"],
        integration_name="Clusterkit billing",
        integration_version="1",
    )
    token = await client.secrets.resolve(REF)
    with httpx.Client(
        base_url=f"https://api.cloudflare.com/client/v4/accounts/{ACCOUNT_ID}/",
        headers={"Authorization": f"Bearer {token}"},
        timeout=30,
    ) as api:
        print(json.dumps(report(api, dates), default=str, indent=2))


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except Exception as exc:  # noqa: BLE001 - never echo provider errors or raw responses
        sys.exit(
            f"Billing read failed ({type(exc).__name__}). Check Hermes access and API response format."
        )
