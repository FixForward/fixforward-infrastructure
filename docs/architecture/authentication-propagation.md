# FixForward Authentication Propagation Architecture

## 1. Purpose

Define how user authentication and service identities are propagated and validated across FixForward microservices.

## 2. User Authentication Flow

1. A customer, provider or administrator authenticates through the Identity Service.
2. Identity Service issues a signed JWT.
3. The client sends the JWT as a Bearer token to the API Gateway.
4. API Gateway validates the token.
5. API Gateway forwards the original Bearer token to the destination microservice.
6. The downstream microservice independently validates the JWT.
7. The downstream service checks the user's roles and permissions.
8. The service performs resource ownership checks before accessing protected resources.

## 3. JWT Claims

The user access token should contain:

- sub: Unique user identifier
- roles: User roles
- iss: Identity Service issuer
- aud: Intended API audience
- iat: Issued-at timestamp
- exp: Expiration timestamp
- jti: Unique token identifier

The final claim names and formats must be consistent across services.

## 4. JWT Validation

The API Gateway and every downstream service must validate:

- Token signature
- Trusted issuer
- Intended audience
- Expiration
- Required claims

Expired, malformed or invalid tokens must be rejected.

## 5. Token Propagation

The API Gateway forwards the original Bearer token to downstream services.

Downstream services must not blindly trust user identity headers supplied by external clients.

Any externally supplied identity headers must be removed or overwritten at the gateway.

## 6. Authorization

Each microservice is responsible for enforcing authorization over its own resources.

Examples:

- Product Service verifies product ownership.
- Document Service verifies document access permissions.
- Repair Request Service verifies repair request ownership.
- Provider Service verifies provider permissions.
- Administrative operations require appropriate administrative roles.

## 7. Service-to-Service Authentication

Internal service-to-service communication should use short-lived service identity tokens based on OAuth2 client credentials.

Each service must have an individual identity and least-privilege permissions.

Service credentials must be stored securely and must never be committed to Git.

## 8. RabbitMQ Security

- Services authenticate to RabbitMQ using individual service credentials where practical.
- Exchanges and queues use appropriate access permissions.
- Event consumers validate event structure and schema version.
- Events must not contain access tokens or unnecessary sensitive information.
- Consumers must enforce their own authorization and data isolation rules.

## 9. Security Requirements

- Never trust client-supplied user IDs for ownership decisions.
- Never trust unvalidated JWT claims.
- Never expose private documents without authorization.
- Enforce customer data isolation.
- Use HTTPS outside local development.
- Keep authentication secrets outside source control.
- Log security events without exposing tokens or passwords.

## 10. Implementation Ownership

- Identity Service: JWT issuance and service identity support.
- API Gateway: Initial JWT validation and token propagation.
- Every downstream service: Independent JWT validation and resource authorization.
- Infrastructure: Secure secrets, networking and service configuration.

Status: Approved

Approved by: Kashyap and Raja
Approval date: 25 November 2026

Decision:
1. The API Gateway and every downstream microservice independently validate user JWTs.
2. Internal service-to-service authentication uses OAuth2 client credentials with individual service identities.
3. Service access tokens must be short-lived.
4. Each service remains responsible for enforcing its own authorization and resource ownership checks.
5. Mutual TLS (mTLS) is not required for the initial implementation and may be considered in a future security enhancement.