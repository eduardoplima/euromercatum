"""Canonical, source-agnostic representation of a public procurement notice.

This is the hand-maintained Python (pydantic v2) mirror of the ``tenders`` table
(db/migrations/0001_initial_schema.sql) and of the zod schema in
``src/unified-tender.ts``. Both mirrors MUST stay field-for-field identical; the
JSON fixtures under ``./fixtures`` are the shared contract validated by both the
vitest and pytest suites (spec 000, "Resolucoes de verificacao").

Rigidity rule: a NOT NULL column is required here; a nullable column is typed
``| None`` with a default of ``None``. DB-side defaults still produce a concrete
value on the normalized object, so default-bearing NOT NULL columns are required.

Money: ``value_amount`` is a ``Decimal`` (never float), mirroring Postgres
numeric(18,2) and decision 4 of spec 000. On the JSON/zod side it travels as a
decimal string; pydantic coerces that string into ``Decimal`` losslessly.
"""

from __future__ import annotations

import re
from decimal import Decimal
from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, field_validator

TenderSource = Literal["TED", "PNCP"]
TenderStatus = Literal["open", "closed", "awarded", "cancelled", "unknown"]
# Mirrors the agreement_flag values produced by spec 021.
AgreementFlag = Literal["covered", "below_threshold", "excluded", "check"]

# Fixed-length ISO codes, matching the char(N) columns.
CountryCode = Annotated[str, Field(min_length=2, max_length=2)]
CurrencyCode = Annotated[str, Field(min_length=3, max_length=3)]
LanguageCode = Annotated[str, Field(min_length=2, max_length=2)]


class UnifiedTender(BaseModel):
    """Field-for-field mirror of the ``tenders`` table."""

    model_config = ConfigDict(extra="forbid", frozen=True)

    # Identity ---------------------------------------------------------------
    id: UUID | None = None
    source: TenderSource
    source_id: Annotated[str, Field(min_length=1)]
    source_url: str | None = None

    # Descriptive ------------------------------------------------------------
    title: str | None = None
    description: str | None = None

    # Buyer ------------------------------------------------------------------
    buyer_name: str | None = None
    buyer_tax_id: str | None = None
    buyer_country: CountryCode
    buyer_region: str | None = None

    # Procedure --------------------------------------------------------------
    procedure_type: str | None = None
    modality_code: int | None = None

    # Classification ---------------------------------------------------------
    cpv_codes: list[str]
    catmat_codes: list[str]

    # Money ------------------------------------------------------------------
    value_amount: Decimal | None = None
    value_currency: CurrencyCode | None = None
    value_is_secret: bool

    # Timeline (UTC) ---------------------------------------------------------
    published_at: AwareDatetime | None = None
    opening_at: AwareDatetime | None = None
    deadline_at: AwareDatetime | None = None

    # State ------------------------------------------------------------------
    status: TenderStatus
    language: LanguageCode | None = None
    agreement_flag: AgreementFlag | None = None

    # Provenance -------------------------------------------------------------
    raw: dict[str, Any]
    ingested_at: AwareDatetime
    updated_at: AwareDatetime

    # Validators -------------------------------------------------------------
    @field_validator("value_amount", mode="before")
    @classmethod
    def validate_value_amount_decimal_string(
        cls, v: Any
    ) -> Any:
        """Reject decimal strings that don't match the same regex as the zod
        schema (``/^-?\\d+(\\.\\d+)?$/``).  Decimal and None values are passed
        through unchanged so internal pipeline code that already holds a
        ``Decimal`` instance is not affected.
        """
        if v is None or isinstance(v, Decimal):
            return v
        if isinstance(v, str):
            if not re.fullmatch(r"-?\d+(\.\d+)?", v):
                raise ValueError(
                    "value_amount must be a decimal string matching "
                    "/^-?\\d+(\\.\\d+)?$/ (no scientific notation, no leading "
                    "sign +, no trailing/leading dots)"
                )
        return v
