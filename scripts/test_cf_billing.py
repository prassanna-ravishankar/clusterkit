"""Run with uv run --with onepassword-sdk --with httpx python -m unittest discover -s scripts."""

import json
import unittest

import httpx
from cf_billing import report, summarize


def row(amount, start="2026-11-24", end="2026-11-25", currency="USD"):
    return {
        "BillingPeriodStart": start,
        "ChargePeriodEnd": end,
        "BillingCurrency": currency,
        "BilledCost": amount,
        "ServiceName": "Memory",
        "CumulatedContractedCost": 999,
    }


class BillingTest(unittest.TestCase):
    def test_cycles_and_currencies_stay_separate(self):
        rows = [
            row("0.015", end="2026-11-26"),
            row("-0.001"),
            row(2, currency="EUR"),
            row(0, "2026-12-24", "2026-12-25"),
        ]
        eur, usd, current = summarize(rows)
        self.assertEqual(eur["metered"], "2")
        self.assertEqual(usd["metered"], "0.014")
        self.assertEqual(usd["end_exclusive"], "2026-11-26")
        self.assertEqual(current["services"], {})

    def test_output_is_allowlisted(self):
        def handle(request):
            self.assertEqual(request.method, "GET")
            if request.url.path == "/billing/history":
                data = [
                    {
                        "type": "invoice",
                        "occurred_at": "today",
                        "currency": "usd",
                        "amount": 7,
                        "amount_remaining": 0,
                        "status": "CLOSED",
                        "source": "private",
                    }
                ]
            elif request.url.path == "/subscriptions":
                data = [
                    {
                        "rate_plan": {"public_name": "Workers"},
                        "price": 5,
                        "frequency": "monthly",
                        "state": "Paid",
                        "currency": "USD",
                        "client_secrets": "private",
                    }
                ]
            else:
                self.assertEqual(request.url.params["from"], "2026-11-24")
                data = [row(2)]
            return httpx.Response(200, json={"success": True, "result": data})

        with httpx.Client(
            base_url="https://example.invalid", transport=httpx.MockTransport(handle)
        ) as api:
            output = report(api, {"from": "2026-11-24", "to": "2026-12-24"})
        self.assertNotIn("private", json.dumps(output))
        self.assertEqual(output["metered_usage"][0]["metered"], "2")

    def test_partial_usage_is_rejected(self):
        def handle(request):
            info = {"total_pages": 2} if request.url.path == "/billable-usage" else {}
            return httpx.Response(
                200, json={"success": True, "result": [row(3)], "result_info": info}
            )

        with (
            httpx.Client(
                base_url="https://example.invalid",
                transport=httpx.MockTransport(handle),
            ) as api,
            self.assertRaisesRegex(SystemExit, "partial data"),
        ):
            report(api, {})

    def test_missing_data_is_not_zero(self):
        for status in (200, 403):

            def handle(request, status=status):
                return httpx.Response(status, json={"success": True, "result": []})

            with (
                httpx.Client(
                    base_url="https://example.invalid",
                    transport=httpx.MockTransport(handle),
                ) as api,
                self.assertRaises(SystemExit),
            ):
                report(api, {})
