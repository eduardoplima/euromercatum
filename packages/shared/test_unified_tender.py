"""Contract test: the pydantic mirror must validate the same fixtures as zod.

Both ``tender_ted_sample.json`` and ``tender_pncp_sample.json`` are the shared
contract between the TypeScript (zod) and Python (pydantic) mirrors of
``UnifiedTender`` (spec 000). If this test and its vitest twin disagree, one of
the two mirrors has drifted from the ``tenders`` table.
"""

from __future__ import annotations

import json
from decimal import Decimal
from pathlib import Path

import pytest
from pydantic import ValidationError
from unified_tender import UnifiedTender

FIXTURES = Path(__file__).parent / "fixtures"


def _load(name: str) -> dict:
    return json.loads((FIXTURES / name).read_text(encoding="utf-8"))


def test_validates_ted_fixture() -> None:
    tender = UnifiedTender.model_validate(_load("tender_ted_sample.json"))
    assert tender.source == "TED"
    assert tender.modality_code is None
    assert tender.value_amount == Decimal("1250000.00")
    assert tender.value_is_secret is False
    assert tender.cpv_codes == ["33696500", "33696300"]


def test_validates_pncp_fixture_with_secret_budget() -> None:
    tender = UnifiedTender.model_validate(_load("tender_pncp_sample.json"))
    assert tender.source == "PNCP"
    assert tender.modality_code == 6
    assert tender.value_is_secret is True
    assert tender.value_amount is None
    assert tender.catmat_codes == ["150420", "150419"]


def test_rejects_bad_source_enum() -> None:
    broken = _load("tender_ted_sample.json")
    broken["source"] = "DNCP"
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)


def test_rejects_missing_required_field() -> None:
    broken = _load("tender_ted_sample.json")
    del broken["buyer_country"]
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)


def test_rejects_non_three_letter_currency() -> None:
    broken = _load("tender_ted_sample.json")
    broken["value_currency"] = "EURO"
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)


def test_rejects_naive_datetime_in_published_at() -> None:
    broken = _load("tender_ted_sample.json")
    broken["published_at"] = "2026-06-11T00:00:00"
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)


def test_rejects_value_amount_scientific_notation() -> None:
    broken = _load("tender_ted_sample.json")
    broken["value_amount"] = "1.2e5"
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)


def test_rejects_unknown_extra_field() -> None:
    broken = _load("tender_ted_sample.json")
    broken["unknown_extra_field"] = "should fail"
    with pytest.raises(ValidationError):
        UnifiedTender.model_validate(broken)
