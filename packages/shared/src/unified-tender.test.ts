import { describe, expect, it } from "vitest";
import tedSample from "../fixtures/tender_ted_sample.json" with { type: "json" };
import pncpSample from "../fixtures/tender_pncp_sample.json" with { type: "json" };
import { UnifiedTender } from "./unified-tender.js";

describe("UnifiedTender (zod)", () => {
  it("parses the TED fixture", () => {
    const parsed = UnifiedTender.parse(tedSample);
    expect(parsed.source).toBe("TED");
    expect(parsed.modality_code).toBeNull();
    expect(parsed.value_amount).toBe("1250000.00");
    expect(parsed.value_is_secret).toBe(false);
    expect(parsed.cpv_codes).toEqual(["33696500", "33696300"]);
  });

  it("parses the PNCP fixture with a secret budget", () => {
    const parsed = UnifiedTender.parse(pncpSample);
    expect(parsed.source).toBe("PNCP");
    expect(parsed.modality_code).toBe(6);
    expect(parsed.value_is_secret).toBe(true);
    expect(parsed.value_amount).toBeNull();
    expect(parsed.catmat_codes).toEqual(["150420", "150419"]);
  });

  it("rejects a fixture with a violated field (bad source enum)", () => {
    const broken = { ...tedSample, source: "DNCP" };
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });

  it("rejects a fixture missing a required field (buyer_country)", () => {
    const broken: Record<string, unknown> = { ...tedSample };
    delete broken.buyer_country;
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });

  it("rejects a non-3-letter currency", () => {
    const broken = { ...tedSample, value_currency: "EURO" };
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });

  it("rejects a naive datetime (no timezone offset) in published_at", () => {
    const broken = { ...tedSample, published_at: "2026-06-11T00:00:00" };
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });

  it("rejects value_amount in scientific notation (1.2e5)", () => {
    const broken = { ...tedSample, value_amount: "1.2e5" };
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });

  it("rejects an object with an unknown extra field", () => {
    const broken = { ...tedSample, unknown_extra_field: "should fail" };
    expect(() => UnifiedTender.parse(broken)).toThrow();
  });
});
