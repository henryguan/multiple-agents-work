#!/usr/bin/env bash
# Creates ./shop-demo: a small order service with 3 independent jobs,
# each with failing tests that define "done". Needs git and Python 3.9+.
set -euo pipefail
[ -e shop-demo ] && { echo "shop-demo already exists here"; exit 1; }
mkdir -p shop-demo/shop shop-demo/tests && cd shop-demo
touch shop/__init__.py tests/__init__.py
printf '__pycache__/\n.claude/worktrees/\n' > .gitignore

cat > shop/pricing.py <<'PY'
def order_total(items, discount_percent=0):
    """Total in cents. items: list of {"sku", "price_cents", "qty"}."""
    subtotal = sum(i["price_cents"] for i in items)  # BUG: ignores qty
    return subtotal - subtotal * discount_percent    # BUG: percent used as a fraction
PY
cat > shop/export.py <<'PY'
def orders_to_csv(orders):
    """Return CSV text with header id,customer,total_cents."""
    raise NotImplementedError
PY
cat > shop/validation.py <<'PY'
def validate_order(order):
    """Return a list of error strings; an empty list means valid."""
    raise NotImplementedError
PY
cat > tests/test_pricing.py <<'PY'
import unittest
from shop.pricing import order_total

ITEMS = [{"sku": "A", "price_cents": 1000, "qty": 2}, {"sku": "B", "price_cents": 500, "qty": 1}]

class PricingTest(unittest.TestCase):
    def test_uses_quantity(self):
        self.assertEqual(order_total(ITEMS), 2500)
    def test_percent_discount(self):
        self.assertEqual(order_total(ITEMS, 10), 2250)
PY
cat > tests/test_export.py <<'PY'
import csv, io, unittest
from shop.export import orders_to_csv

class ExportTest(unittest.TestCase):
    def test_comma_in_name_survives(self):
        text = orders_to_csv([{"id": 1, "customer": "Smith, Ann", "total_cents": 2500}])
        rows = list(csv.reader(io.StringIO(text)))
        self.assertEqual(rows, [["id", "customer", "total_cents"], ["1", "Smith, Ann", "2500"]])
    def test_empty_has_header(self):
        self.assertEqual(orders_to_csv([]).strip(), "id,customer,total_cents")
PY
cat > tests/test_validation.py <<'PY'
import unittest
from shop.validation import validate_order

class ValidationTest(unittest.TestCase):
    def test_valid(self):
        self.assertEqual(validate_order({"customer": "Ann", "items": [{"sku": "A", "qty": 1}]}), [])
    def test_missing_customer_and_items(self):
        self.assertEqual(len(validate_order({"customer": "", "items": []})), 2)
    def test_bad_quantity(self):
        self.assertEqual(len(validate_order({"customer": "Ann", "items": [{"sku": "A", "qty": 0}]})), 1)
PY
git init -q -b main
git add .
git -c user.name=Demo -c user.email=demo@example.com commit -qm "Starter shop with failing tests"
echo "Ready: cd shop-demo && python3 -m unittest"
