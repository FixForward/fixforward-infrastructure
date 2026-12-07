# RabbitMQ Event Contract — J2.5–J2.7

**Status:** Jointly agreed by Kashyap and Raja. This is the canonical contract for AI repair-assessment events.
**Producer:** `fixforward-ai-service`
**Consumer:** `fixforward-repair-request-service`
**Contract version:** 1

## 1. Topology (J2.5)

| Element | Name | Properties / ownership |
|---|---|---|
| Main exchange | `fixforward.events` | Durable topic exchange; producer declares/uses it and shared infrastructure may provision it |
| Consumer queue | `fixforward.repair-request-service.ai-assessment` | Durable; owned and declared by Repair Request Service |
| Completion route | `ai.repair-assessment.completed.v1` | Bound by the consumer queue |
| Terminal failure route | `ai.repair-assessment.failed.v1` | Bound by the same consumer queue |
| Dead-letter exchange | `fixforward.events.dlx` | Durable direct exchange |
| Dead-letter queue | `fixforward.repair-request-service.ai-assessment.dlq` | Durable; owned by Repair Request Service / shared infrastructure |
| DLQ routing key | `repair-request-service.ai-assessment.dead` | Main queue dead-letters here through the DLX |

The main queue is configured with `x-dead-letter-exchange=fixforward.events.dlx` and `x-dead-letter-routing-key=repair-request-service.ai-assessment.dead`. The DLQ is bound to the direct DLX with that routing key.

The AI Service declares/uses the main topic exchange only. It must not declare the Repair Request Service's queue, binding, DLX association or DLQ. The Repair Request Service owns its consumer topology; shared infrastructure may provision shared exchanges consistently.

Both event routes are bound to the single consumer queue. Consumer retry scheduling, retry attempt limits and DLQ replay policy belong to the Repair Request Service and its infrastructure. No numeric retry limit is fixed by this contract.

## 2. Event names and routing (J2.6)

| Event name (`eventName`) | Routing key | Producer |
|---|---|---|
| `AIRepairAssessmentCompleted` | `ai.repair-assessment.completed.v1` | `fixforward-ai-service` |
| `AIRepairAssessmentFailed` | `ai.repair-assessment.failed.v1` | `fixforward-ai-service` |

These names and routing keys are case-sensitive and must be used exactly. The initial consumer is FixForward Repair Request Service.

## 3. Common envelope (J2.7)

Every event is a JSON object with these required fields:

| Field | Type | Meaning |
|---|---|---|
| `eventId` | UUID string | Unique event identity and consumer idempotency key |
| `eventName` | string | Exact event name from §2 |
| `schemaVersion` | integer | Event envelope/data contract version; initially `1` |
| `occurredAt` | ISO-8601 timestamp | Time the terminal outcome event occurred |
| `producer` | string | Exactly `fixforward-ai-service` |
| `correlationId` | UUID string | The associated `repairRequestId` |
| `data` | object | Event-specific payload |

### 3.1 Completion event — schema version 1

Required `data` fields:

| Field | Type | Meaning |
|---|---|---|
| `repairRequestId` | UUID string | Repair request being assessed |
| `aiTaskId` | UUID string | Persisted AI task |
| `assessmentId` | UUID string | Persisted validated assessment |
| `assessmentSchemaVersion` | string | Version of the persisted assessment DTO; currently `"1"` |
| `assessment` | object | The persisted, validated assessment information matching `assessmentSchemaVersion` |

Example (assessment object abbreviated to illustrate the envelope; its internal fields follow the persisted assessment DTO):

```json
{
  "eventId": "2a7e4f4a-1af9-4bd5-a321-75c39edcd913",
  "eventName": "AIRepairAssessmentCompleted",
  "schemaVersion": 1,
  "occurredAt": "2026-12-05T10:30:00Z",
  "producer": "fixforward-ai-service",
  "correlationId": "6170d214-3484-4d9e-a996-c56af173bce9",
  "data": {
    "repairRequestId": "6170d214-3484-4d9e-a996-c56af173bce9",
    "aiTaskId": "4c44d0a1-9702-4b93-b5ad-0c3ef6a5b7d1",
    "assessmentId": "7e7c9529-c8d9-4e44-9efc-59b38374555c",
    "assessmentSchemaVersion": "1",
    "assessment": {}
  }
}
```

The empty assessment object above is illustrative only, not a valid completed assessment payload.

### 3.2 Terminal failure event — schema version 1

Required `data` fields:

| Field | Type | Meaning |
|---|---|---|
| `repairRequestId` | UUID string | Repair request whose assessment failed |
| `aiTaskId` | UUID string | Persisted AI task |
| `failureCode` | string | Sanitised, stable failure code; never a raw exception/message |
| `failureStage` | enum string | One of `PROVIDER_CALL`, `STRUCTURED_OUTPUT`, `ASSESSMENT_VALIDATION` |
| `attemptCount` | integer | Number of attempts made |
| `maxAttempts` | integer | Configured maximum attempts |
| `terminal` | boolean | Always `true` for this event |
| `retryExhaustedAt` | ISO-8601 timestamp | Persisted terminal failure time (`failedAt`) |

Example:

```json
{
  "eventId": "6f1c8dc8-3f62-4b5e-8a9d-e8cb3f598af3",
  "eventName": "AIRepairAssessmentFailed",
  "schemaVersion": 1,
  "occurredAt": "2026-12-05T10:35:00Z",
  "producer": "fixforward-ai-service",
  "correlationId": "6170d214-3484-4d9e-a996-c56af173bce9",
  "data": {
    "repairRequestId": "6170d214-3484-4d9e-a996-c56af173bce9",
    "aiTaskId": "4c44d0a1-9702-4b93-b5ad-0c3ef6a5b7d1",
    "failureCode": "AI_PROVIDER_ERROR",
    "failureStage": "PROVIDER_CALL",
    "attemptCount": 3,
    "maxAttempts": 3,
    "terminal": true,
    "retryExhaustedAt": "2026-12-05T10:35:00Z"
  }
}
```

## 4. Lifecycle and delivery guarantees

- `RETRYING` is an intermediate AI task state and emits no terminal failure event.
- `COMPLETED` emits `AIRepairAssessmentCompleted` only after the assessment and task terminal outcome have been persisted.
- `FAILED` emits `AIRepairAssessmentFailed` only after attempts are exhausted and the terminal failure state has been persisted.
- The terminal outcome and corresponding outbox event are persisted atomically in the AI Service database transaction.
- The producer sends persistent JSON messages and uses publisher confirmations. Unpublished outbox records are retried with capped backoff.
- Delivery is at-least-once, not exactly-once. The consumer deduplicates by `eventId`.
- The consumer validates required envelope/data fields and supported event/schema versions before applying business changes.
- The consumer acknowledges only after successful processing/persistence. Consumer retry and dead-letter behavior is owned by the consumer service.
- Events must not contain raw provider exceptions, prompts, credentials, or unsanitised sensitive content.

## 5. Compatibility and evolution

- Optional additive fields may be introduced compatibly when existing field names, meanings and types remain unchanged.
- Renaming fields, changing field types/semantics, or removing required fields is breaking.
- Breaking changes require a new `schemaVersion` and a versioned routing key (for example, a future `.v2` route).
- Consumers must reject unsupported versions safely and route permanently invalid messages through their agreed dead-letter handling.
- The envelope `schemaVersion` versions the event contract. `assessmentSchemaVersion` independently versions the persisted assessment DTO carried by the completion event.

## 6. Ownership boundaries

- AI Service owns assessment/task lifecycle, validated assessment persistence, terminal event creation and publication/outbox.
- Repair Request Service owns repair-request state changes, event consumption, idempotency records, consumer queue/binding, retry policy and DLQ handling.
- Neither service reads or writes the other service's database.


## 7. Repair request submission event — AI Service consumer

The Repair Request Service producer publishes RepairRequestSubmitted v1 only
after the repair request has been committed. The AI Service owns the consumer
queue and dead-letter resources.

| Element | Value |
|---|---|
| Main exchange | `fixforward.events` (durable topic) |
| Event name | `RepairRequestSubmitted` |
| Producer routing key | `repair-request.submitted.v1` |
| Consumer queue | `fixforward.ai-service.repair-request-submitted` (durable) |
| Dead-letter exchange | `fixforward.events.dlx` (durable direct) |
| Dead-letter queue | `fixforward.ai-service.repair-request-submitted.dlq` (durable) |
| Dead-letter routing key | `ai-service.repair-request-submitted.dead` |

The producer JSON is the flat v1 RepairRequestSubmittedEvent shape:
`eventId` (UUID), `eventType` (exactly `RepairRequestSubmitted`),
`schemaVersion` (integer 1), `occurredAt` (ISO-8601), `repairRequestId`,
`customerId`, `productId`, `status`, `attachmentDocumentIds` (list),
and `faultDetails` containing `id`, `faultDescription`, optional
`errorCode`, and optional `additionalInformation`. The event excludes
document binaries and authentication tokens.

The AI consumer maps the fault description, error code and additional
information into the existing assessment input. Product category, brand,
model, structured symptoms and attempted troubleshooting are not currently
provided and must not be inferred from identifiers. Any enrichment requires
a compatible producer contract extension or a separately agreed authorised
lookup.

The AI Service validates event type, schema version and required identifiers.
It acknowledges only after the assessment orchestration returns successfully.
Transient assessment failures are retried with broker backoff aligned to the
persisted AI retry schedule; exhausted/rejected deliveries are dead-lettered.
AI task uniqueness and completed-task handling protect against duplicate
submission deliveries. The AI Service owns this queue, binding, retry
configuration and DLQ; it does not access the Repair Request database.


## 8. Repair job status notification integration — R6.11 / R7

The Booking and Job Service publishes `RepairJobStatusChanged` v1 on the existing shared exchange and routing key. The initial Notification Service consumer is limited to customer in-app notifications.

| Field | Type | Meaning |
|---|---|---|
| `eventId` | UUID string | Unique event identity and idempotency key |
| `eventType` | string | Exactly `RepairJobStatusChanged` |
| `schemaVersion` | integer | `1` |
| `occurredAt` | ISO-8601 timestamp | Time the committed status transition occurred |
| `repairJobId` | UUID string | Repair job whose status changed |
| `bookingId` | UUID string | Booking associated with the repair job |
| `customerId` | UUID string | Customer recipient ID copied from the Booking aggregate |
| `previousStatus` | string | Status before the transition |
| `newStatus` | string | Status after the transition |

The routing key remains `repair-job.status-changed.v1`; the exchange remains `fixforward.events`. The additive `customerId` field is part of the initial v1 consumer contract and is required by the Notification Service. It is populated by the Booking and Job Service from its locally-owned Booking record. No cross-service database lookup is permitted.

The Notification Service owns a dedicated durable queue bound only to `repair-job.status-changed.v1` and a dedicated dead-letter queue. It maps `customerId` to `RecipientType.CUSTOMER`, creates an in-app `REPAIR_JOB_UPDATE`, and deduplicates by event ID plus notification purpose. The message is acknowledged only after persistence succeeds. Invalid payloads are dead-lettered; transient failures are requeued pending the consumer's controlled retry policy.

This initial agreement does not authorize provider, technician or admin notifications, email delivery, or consumption of AI assessment events. AI assessment recipient mapping remains a separate contract decision. The AI assessment routes and payloads in sections 1–7 are unchanged.
