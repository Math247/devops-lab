"""Fictional shipping rules. Pure functions, no web framework involved."""

from math import ceil
from typing import Literal

Speed = Literal["standard", "express"]

BASE_CENTS = 1_000
CENTS_PER_KG = 200
EXPRESS_MULTIPLIER = 2
FREE_SHIPPING_FROM_CENTS = 20_000


def quote_cents(weight_grams: int, order_total_cents: int, speed: Speed) -> int:
    """Return the shipping price in cents. Every started kilogram is charged."""
    if speed == "standard" and order_total_cents >= FREE_SHIPPING_FROM_CENTS:
        return 0

    price = BASE_CENTS + ceil(weight_grams / 1000) * CENTS_PER_KG
    return price * EXPRESS_MULTIPLIER if speed == "express" else price
