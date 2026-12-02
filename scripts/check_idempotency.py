"""CI check: an incremental run must produce exactly what a full refresh produces."""

import subprocess
import sys

import duckdb

QUERY = "select count(*), sum(net_brl), count(distinct order_id), max(last_event_at) from marts.fct_orders"


def snapshot() -> tuple:
    con = duckdb.connect("lakehouse.duckdb", read_only=True)
    try:
        return con.execute(QUERY).fetchone()
    finally:
        con.close()


def dbt(*args: str) -> None:
    subprocess.run(["dbt", *args, "--quiet"], check=True)


dbt("run", "--select", "fct_orders")  # incremental
incremental = snapshot()
dbt("run", "--select", "fct_orders", "--full-refresh")
full = snapshot()
print(f"incremental={incremental}\nfull_refresh={full}")
sys.exit(0 if incremental == full else 1)
