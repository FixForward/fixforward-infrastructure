# Document Service to AI Service — Document Extraction REST Contract

**Decision:** J2.4
**Status:** Core proposal approved by Kashyap; Raja approval and operational contract details pending.
**Last updated:** 2026-12-01
**Related issues:** [J2.4](https://github.com/FixForward/fixforward-infrastructure/issues/1) · [J2.9](https://github.com/FixForward/fixforward-infrastructure/issues/2)

## 1. Purpose and ownership

Define the internal REST contract used by Document Service to request structured extraction of invoice or warranty OCR text from AI Service.

- Document Service owns document metadata, private file storage, OCR, customer authentication and document-ownership authorization.
- AI Service owns prompt execution, model orchestration and structured AI response validation.
- AI Service must not read Document Service databases or object storage.
- AI output is advisory and must remain pending customer confirmation.

## 2. Endpoint

| Property | Contract |
|---|---|
| Caller | Document Service |
| Receiver | AI Service |
| Method | `POST` |
| Path | `/api/v1/document-extractions` |
| Request content type | `application/json` |
| Response content type | `application/json` |

## 3. Request schema

`DocumentExtractionRequest`:

| Field | Type | Required | Meaning |
|---|---|---:|---|
| `documentId` | UUID | Yes | Document Service document identifier; used for request/response correlation |
| `documentType` | enum | Yes | `INVOICE` or `WARRANTY` |
| `extractedText` | string | Yes | OCR text supplied by Document Service; must not be blank |

Example:

```json
{
  "documentId": "ce197bb3-7397-4bc8-b444-d854c0af10cb",
  "documentType": "INVOICE",
  "extractedText": "Invoice Number: FF-1001\\nPurchase Date: 2026-11-30"
}
```

## 4. Response schema

`DocumentExtractionResponse` contains:

| Field | Type | Meaning |
|---|---|---|
| `documentId` | UUID | Echoes request document ID; AI Service assigns correlation rather than asking the model to generate it |
| `documentType` | enum | Echoes request type: `INVOICE` or `WARRANTY` |
| `schemaVersion` | string | Current schema version is `1` |
| `fields` | object | Typed extraction results |

`DocumentExtractionFields` includes the following:

| Field | Value type |
|---|---|
| `brand` | string |
| `productCategory` | string |
| `modelNumber` | string |
| `serialNumber` | string |
| `purchaseDate` | string, ISO-8601 `yyyy-MM-dd` |
| `purchasePrice` | decimal string |
| `currency` | three-letter uppercase string |
| `warrantyPeriodMonths` | positive integer |
| `warrantyStartDate` | string, ISO-8601 `yyyy-MM-dd` |
| `warrantyEndDate` | string, ISO-8601 `yyyy-MM-dd` |
| `coverageDetails` | string |
| `exclusions` | string |

Each field is represented by an object containing `value`, advisory decimal `confidence`, and source `evidence`. For a missing or ambiguous value, all three are null. `warrantyPeriodMonths.value` is an integer; other values are strings.

## 5. Validation and semantics

1. Missing or ambiguous facts remain null; no inference or fabrication is permitted.
2. If `value` is null, `confidence` and `evidence` must also be null.
3. For a present value, confidence must be between 0 and 1 inclusive.
4. Evidence for a present value must be found in the OCR text supplied in the request.
5. Dates use ISO-8601 `yyyy-MM-dd`.
6. Purchase price is represented as a decimal string to avoid binary floating-point currency rounding.
7. Currency is a three-letter uppercase code.
8. Warranty period, when present, is a positive number of months.
9. Warranty end date must not precede warranty start date when both are present.
10. AI output remains advisory and pending customer confirmation; it is not verified Product Passport data.

## 6. Authentication

See [Document Service to AI Service authentication decision](../architecture/document-service-ai-service-authentication.md) and the existing [FixForward authentication propagation architecture](../architecture/authentication-propagation.md).

## 7. Error handling

The current AI Service implementation returns HTTP 502 for AI provider failures and invalid structured model output. The current prototype token filter returns HTTP 401 for a missing/incorrect token and HTTP 503 when its server-side token is not configured.

The common error envelope and status semantics must be aligned with J2.8 before the cross-service contract is production-final.

## 8. Operational decisions still open

- Maximum OCR text/request payload size.
- Request timeout and retry policy.
- Idempotency behaviour and duplicate request handling.
- Correlation/request ID requirements, if any beyond `documentId`.
- J2.8 common error envelope alignment.
- Raja's explicit approval of the core method/path and schema.

## 9. Approval record

- Kashyap: approved the core method, path, request/response fields and extraction semantics on 2026-12-01.
- Raja: pending.
- Decision status: partially approved; not joint-final until Raja approves and the remaining operational decisions are recorded.

## 10. Implementation references

- AI Service: `FixForward/fixforward-ai-service`.
- AI Service PR #2: https://github.com/FixForward/fixforward-ai-service/pull/2.
- AI Service tracking issue: https://github.com/FixForward/fixforward-ai-service/issues/1.