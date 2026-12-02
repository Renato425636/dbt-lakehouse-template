"""Generate deterministic synthetic seed data.

Run: python scripts/generate_seeds.py
Everything is invented: no real customers, products or orders.
Includes the messiness real sources have: duplicate order events, mixed-case
status values and late-arriving updates, so the staging layer has work to do.
"""

from __future__ import annotations

import csv
import random
from datetime import datetime, timedelta
from pathlib import Path

SEEDS = Path(__file__).parents[1] / "seeds"
rng = random.Random(2026)

STATES = ["SP", "RJ", "MG", "PR", "RS", "BA", "SC", "PE", "GO", "DF"]
CATEGORIES = {"eletronicos": (300, 4000), "casa": (40, 900), "moda": (30, 600), "livros": (20, 180)}


def write(name: str, header: list[str], rows: list[list[object]]) -> None:
    with (SEEDS / f"{name}.csv").open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


def main() -> None:
    SEEDS.mkdir(exist_ok=True)

    customers = []
    for i in range(300):
        signup = datetime(2025, 1, 1) + timedelta(days=rng.randint(0, 600))
        customers.append([f"c{i:04d}", rng.choice(STATES), signup.date().isoformat(),
                          rng.choice(["web", "app", "app", "marketplace"])])
    write("raw_customers", ["customer_id", "state", "signup_date", "acquisition_channel"], customers)

    products = []
    for i in range(60):
        cat = rng.choice(list(CATEGORIES))
        lo, hi = CATEGORIES[cat]
        products.append([f"p{i:03d}", cat, f"{rng.uniform(lo, hi):.2f}"])
    write("raw_products", ["product_id", "category", "list_price_brl"], products)

    events, items = [], []
    start = datetime(2026, 9, 1)
    for o in range(2_000):
        order_id = f"o{o:05d}"
        cust = rng.choice(customers)[0]
        created = start + timedelta(minutes=rng.randint(0, 60 * 24 * 90))
        n_items = rng.choice([1, 1, 1, 2, 2, 3])
        for line in range(n_items):
            p = rng.choice(products)
            qty = rng.choice([1, 1, 1, 2])
            items.append([order_id, line + 1, p[0], qty, p[2]])
        path = ["created", "paid", "shipped", "delivered"] if rng.random() > 0.1 else ["created", "cancelled"]
        ts = created
        for status in path:
            # sources are inconsistent about casing
            shown = status.upper() if rng.random() < 0.05 else status
            events.append([f"{order_id}-{status}", order_id, cust, shown, ts.isoformat(sep=" "),
                           (ts + timedelta(minutes=rng.choice([0, 1, 2, 5, 60 * 30]))).isoformat(sep=" ")])
            ts += timedelta(hours=rng.randint(1, 48))
        if rng.random() < 0.03:  # at-least-once delivery
            events.append(events[-1])
    write("raw_order_events", ["event_id", "order_id", "customer_id", "status", "event_ts", "ingested_at"], events)
    write("raw_order_items", ["order_id", "line_number", "product_id", "quantity", "unit_price_brl"], items)
    print(f"customers={len(customers)} products={len(products)} events={len(events)} items={len(items)}")


if __name__ == "__main__":
    main()
