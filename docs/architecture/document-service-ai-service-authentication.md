# Document Service to AI Service — Authentication Decision

**Decision:** J2.9
**Status:** OAuth2 client-credentials approach approved by Kashyap for this integration; Raja's integration approval and implementation parameters pending.
**Last updated:** 2026-12-01
**Related issues:** [J2.9](https://github.com/FixForward/fixforward-infrastructure/issues/2) · [J2.4](https://github.com/FixForward/fixforward-infrastructure/issues/1)

## 1. Source architecture

The repository-wide [FixForward Authentication Propagation Architecture](./authentication-propagation.md) is already approved by Kashyap and Raja on 2026-11-25. It specifies OAuth2 client credentials for internal service-to-service communication, individual service identities, short-lived service access tokens and least-privilege permissions. It also states that mTLS is not required for the initial implementation.

This document records how that architecture applies to Document Service calling AI Service. It does not replace or contradict the repository-wide architecture.

## 2. Proposed integration roles

- Document Service: OAuth2 client using its own service identity.
- AI Service: protected resource server.
- Token issuer: approved FixForward service-identity token issuer; exact endpoint and current Identity Service capability must be confirmed.
- Token audience: AI Service, with the exact audience identifier to be agreed.
- Permission: least-privilege permission/scope allowing invoice/warranty extraction invocation; exact value to be agreed.

## 3. Proposed request flow

1. Document Service completes customer authentication, document ownership authorization and OCR retrieval.
2. Document Service obtains a short-lived service access token using the OAuth2 client-credentials grant and its individual service identity.
3. Document Service sends the access token as `Authorization: Bearer <service-access-token>` when calling `POST /api/v1/document-extractions`.
4. AI Service validates the token signature, trusted issuer, intended audience, expiry and required permission/scope.
5. AI Service rejects missing, malformed, expired or insufficiently privileged tokens.
6. AI Service performs its own request validation and extraction processing.
7. The customer's JWT is not forwarded for this internal extraction operation. Document Service remains responsible for customer identity and document ownership.

## 4. Security requirements

- Each service has an individual identity; do not share a global service identity across services.
- Service access tokens are short-lived and renewed according to the agreed token lifecycle.
- Apply least privilege; the Document Service identity must only receive the permission required to invoke document extraction.
- Store client credentials and signing/validation configuration in protected secret management, never in source control.
- Use HTTPS outside local development.
- Do not log access tokens, client secrets, OCR source text or provider API keys.
- AI Service must independently enforce its resource-server authentication and authorization checks.
- Do not trust caller-supplied identity headers as a substitute for validated token claims.

## 5. Current implementation discrepancy

The current AI Service feature branch uses a static shared `X-Service-Token` / `AI_SERVICE_SHARED_TOKEN` filter. This is a prototype/local-development mechanism and is not approved as the production service identity.

Before production integration, replace the static shared-token filter with OAuth2 resource-server validation aligned with the agreed issuer, audience and permission/scope. The Document Service caller must obtain and send a short-lived OAuth2 client-credentials token.

Any temporary continued use of the static token must be explicitly limited to local development, kept out of production configuration, and removed as part of the OAuth2 implementation. No production exception is approved by this document.

## 6. Implementation parameters requiring joint confirmation

- Token issuer/token endpoint and confirmation that the current Identity Service supports service client credentials.
- Client registration and secure client credential provisioning for Document Service.
- Exact AI Service audience value.
- Exact least-privilege scope/permission name.
- Access-token lifetime, caching and renewal behaviour.
- Signing-key/JWKS discovery or the approved signature-validation configuration.
- Local development and automated-test approach without committing secrets.
- Migration/removal plan for the current static-token filter.
- Raja's explicit approval of the integration mapping and implementation plan.

## 7. Approval record

- Kashyap: approved applying the OAuth2 client-credentials architecture to Document Service → AI Service on 2026-12-01.
- Raja: pending integration approval and implementation parameter decisions.
- Decision status: architecture approach accepted by Kashyap; not jointly implementation-final.

## 8. References

- Repository-wide authentication architecture: `docs/architecture/authentication-propagation.md`.
- J2.9 tracking issue: https://github.com/FixForward/fixforward-infrastructure/issues/2.
- J2.4 REST contract: `docs/api/document-extraction-api.md`.
- AI Service PR #2: https://github.com/FixForward/fixforward-ai-service/pull/2.