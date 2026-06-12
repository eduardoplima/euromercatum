import { z } from "zod";

/**
 * Canonical, source-agnostic representation of a public procurement notice.
 *
 * This schema is the hand-maintained TypeScript mirror of the `tenders` table
 * (db/migrations/0001_initial_schema.sql) and of the pydantic model in
 * `unified_tender.py`. Both mirrors MUST stay field-for-field identical; the
 * fixtures under ./fixtures are the shared contract that the vitest and pytest
 * suites validate against to keep them in sync (spec 000, "Resolucoes de
 * verificacao").
 *
 * Rigidity rule: a NOT NULL column is required here; a nullable column is
 * `.nullable()`. DB-side defaults still produce a concrete value on the
 * normalized object, so default-bearing NOT NULL columns are required too.
 *
 * Money: `value_amount` is carried as a decimal STRING, never a float, to
 * preserve the precision of Postgres numeric(18,2) across JSON boundaries
 * (spec 000, decision 4). The pydantic side maps it to Decimal.
 */

export const TENDER_SOURCES = ["TED", "PNCP"] as const;
export const TENDER_STATUSES = [
  "open",
  "closed",
  "awarded",
  "cancelled",
  "unknown",
] as const;

/** Mirrors the `agreement_flag` values produced by spec 021. */
export const AGREEMENT_FLAGS = [
  "covered",
  "below_threshold",
  "excluded",
  "check",
] as const;

const decimalString = z
  .string()
  .regex(/^-?\d+(\.\d+)?$/, "value_amount must be a decimal string");

const isoCountry = z.string().length(2);
const isoCurrency = z.string().length(3);
const isoLanguage = z.string().length(2);

export const UnifiedTender = z
  .object({
    // Identity ----------------------------------------------------------------
    id: z.string().uuid().nullable(),
    source: z.enum(TENDER_SOURCES),
    source_id: z.string().min(1),
    source_url: z.string().nullable(),

    // Descriptive -------------------------------------------------------------
    title: z.string().nullable(),
    description: z.string().nullable(),

    // Buyer -------------------------------------------------------------------
    buyer_name: z.string().nullable(),
    buyer_tax_id: z.string().nullable(),
    buyer_country: isoCountry,
    buyer_region: z.string().nullable(),

    // Procedure ---------------------------------------------------------------
    procedure_type: z.string().nullable(),
    modality_code: z.number().int().nullable(),

    // Classification ----------------------------------------------------------
    cpv_codes: z.array(z.string()),
    catmat_codes: z.array(z.string()),

    // Money -------------------------------------------------------------------
    value_amount: decimalString.nullable(),
    value_currency: isoCurrency.nullable(),
    value_is_secret: z.boolean(),

    // Timeline (UTC) ----------------------------------------------------------
    published_at: z.string().datetime({ offset: true }).nullable(),
    opening_at: z.string().datetime({ offset: true }).nullable(),
    deadline_at: z.string().datetime({ offset: true }).nullable(),

    // State -------------------------------------------------------------------
    status: z.enum(TENDER_STATUSES),
    language: isoLanguage.nullable(),
    agreement_flag: z.enum(AGREEMENT_FLAGS).nullable(),

    // Provenance --------------------------------------------------------------
    raw: z.record(z.string(), z.unknown()),
    ingested_at: z.string().datetime({ offset: true }),
    updated_at: z.string().datetime({ offset: true }),
  })
  .strict();

export type UnifiedTender = z.infer<typeof UnifiedTender>;
