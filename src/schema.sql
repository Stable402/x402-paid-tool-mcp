-- x402-paid-tool-mcp: D1 schema + seed data
-- Protocol comparison database for the getProtocolComparison paid tool

DROP TABLE IF EXISTS protocol_partners;
DROP TABLE IF EXISTS protocol_features;
DROP TABLE IF EXISTS protocols;

-- ── Protocols ───────────────────────────────────────────────────────────────

CREATE TABLE protocols (
  slug            TEXT PRIMARY KEY,
  name            TEXT NOT NULL,
  description     TEXT NOT NULL,
  settlement_chain TEXT NOT NULL,
  spec_url        TEXT,
  status          TEXT NOT NULL DEFAULT 'active',
  created_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

INSERT INTO protocols (slug, name, description, settlement_chain, spec_url) VALUES
  ('x402', 'x402 Payment Protocol', 'HTTP-native payment protocol using the 402 status code. Agents pay APIs directly with USDC via EIP-3009 signed transfers. No accounts, no API keys.', 'Base (EVM)', 'https://www.x402.org/'),
  ('acp', 'Agent Commerce Protocol', 'Stripe-backed protocol for machine-to-machine payments. Uses PaymentIntents with crypto settlement. Facilitator-mediated with fiat off-ramp.', 'Base (EVM) / Fiat', 'https://docs.stripe.com/payments/machine'),
  ('ap2', 'Agentic Purchasing Protocol', 'Google-led trust framework for agentic commerce. Three-mandate flow (Intent → Cart → Payment) with Verifiable Digital Credentials. Settlement-agnostic — can bridge to x402.', 'Settlement-agnostic', 'https://ap2-protocol.org/'),
  ('ucp', 'Universal Commerce Protocol', 'PayPal-backed protocol for structured agent-to-merchant commerce. Discovery, negotiation, and fulfillment in a single flow. JSON-LD product schema.', 'PayPal / Fiat', 'https://universalcommerce.org/');

-- ── Features ────────────────────────────────────────────────────────────────

CREATE TABLE protocol_features (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  protocol_slug   TEXT NOT NULL REFERENCES protocols(slug),
  category        TEXT NOT NULL,
  feature         TEXT NOT NULL,
  value           TEXT NOT NULL
);

-- x402 features
INSERT INTO protocol_features (protocol_slug, category, feature, value) VALUES
  ('x402', 'settlement', 'chain', 'Base (EVM), Solana'),
  ('x402', 'settlement', 'asset', 'USDC'),
  ('x402', 'settlement', 'mechanism', 'EIP-3009 signed transfer'),
  ('x402', 'settlement', 'finality', '~2 seconds (Base L2)'),
  ('x402', 'settlement', 'testnet', 'Base Sepolia'),
  ('x402', 'trust', 'model', 'Facilitator-verified (CDP, Stripe)'),
  ('x402', 'trust', 'identity', 'Wallet address (pseudonymous)'),
  ('x402', 'trust', 'authorization', 'EIP-3009 transferWithAuthorization'),
  ('x402', 'integration', 'transport', 'HTTP (402 status code + headers)'),
  ('x402', 'integration', 'middleware', 'Cloudflare Workers, Express, Hono'),
  ('x402', 'integration', 'mcp_support', 'Yes — paidTool via Agents SDK'),
  ('x402', 'integration', 'client_sdk', '@x402/fetch, @x402/evm'),
  ('x402', 'cost', 'per_transaction', '$0 facilitator fee (CDP free tier)'),
  ('x402', 'cost', 'gas', '~$0.001 (Base L2)'),
  ('x402', 'cost', 'minimum_payment', '$0.001 (protocol minimum)');

-- ACP features
INSERT INTO protocol_features (protocol_slug, category, feature, value) VALUES
  ('acp', 'settlement', 'chain', 'Base (EVM) + Stripe fiat'),
  ('acp', 'settlement', 'asset', 'USDC + fiat currencies'),
  ('acp', 'settlement', 'mechanism', 'Stripe PaymentIntent with crypto capture'),
  ('acp', 'settlement', 'finality', 'Stripe processing time (~seconds)'),
  ('acp', 'settlement', 'testnet', 'Stripe test mode'),
  ('acp', 'trust', 'model', 'Stripe as facilitator and identity provider'),
  ('acp', 'trust', 'identity', 'Stripe Connect account'),
  ('acp', 'trust', 'authorization', 'Stripe API keys + PaymentIntent confirmation'),
  ('acp', 'integration', 'transport', 'HTTP REST API'),
  ('acp', 'integration', 'middleware', 'Stripe SDK (Node, Python, Ruby, Go)'),
  ('acp', 'integration', 'mcp_support', 'Planned'),
  ('acp', 'integration', 'client_sdk', 'Stripe SDK'),
  ('acp', 'cost', 'per_transaction', '2.9% + $0.30 (standard Stripe)'),
  ('acp', 'cost', 'gas', 'N/A (Stripe-abstracted)'),
  ('acp', 'cost', 'minimum_payment', '$0.50 (Stripe minimum)');

-- AP2 features
INSERT INTO protocol_features (protocol_slug, category, feature, value) VALUES
  ('ap2', 'settlement', 'chain', 'Settlement-agnostic (pluggable)'),
  ('ap2', 'settlement', 'asset', 'Defined by settlement extension'),
  ('ap2', 'settlement', 'mechanism', 'Mandate → settlement extension (x402, card, etc.)'),
  ('ap2', 'settlement', 'finality', 'Depends on settlement extension'),
  ('ap2', 'settlement', 'testnet', 'N/A (trust layer, not settlement)'),
  ('ap2', 'trust', 'model', 'Three-mandate Verifiable Digital Credentials'),
  ('ap2', 'trust', 'identity', 'DID-based principal identity'),
  ('ap2', 'trust', 'authorization', 'Intent Mandate → Cart Mandate → Payment Mandate'),
  ('ap2', 'integration', 'transport', 'Google A2A (Agent-to-Agent protocol)'),
  ('ap2', 'integration', 'middleware', 'A2A SDK (Python, TypeScript)'),
  ('ap2', 'integration', 'mcp_support', 'Via A2A-to-MCP bridge'),
  ('ap2', 'integration', 'client_sdk', 'A2A SDK + AP2 extension'),
  ('ap2', 'cost', 'per_transaction', 'No protocol fee (open standard)'),
  ('ap2', 'cost', 'gas', 'Depends on settlement extension'),
  ('ap2', 'cost', 'minimum_payment', 'No protocol minimum');

-- UCP features
INSERT INTO protocol_features (protocol_slug, category, feature, value) VALUES
  ('ucp', 'settlement', 'chain', 'PayPal rails'),
  ('ucp', 'settlement', 'asset', 'Fiat currencies, PayPal balance, PYUSD'),
  ('ucp', 'settlement', 'mechanism', 'PayPal order capture'),
  ('ucp', 'settlement', 'finality', 'PayPal processing time'),
  ('ucp', 'settlement', 'testnet', 'PayPal sandbox'),
  ('ucp', 'trust', 'model', 'PayPal as trust anchor'),
  ('ucp', 'trust', 'identity', 'PayPal merchant/buyer accounts'),
  ('ucp', 'trust', 'authorization', 'OAuth 2.0 + PayPal order flow'),
  ('ucp', 'integration', 'transport', 'HTTP REST + JSON-LD'),
  ('ucp', 'integration', 'middleware', 'PayPal SDK'),
  ('ucp', 'integration', 'mcp_support', 'Planned'),
  ('ucp', 'integration', 'client_sdk', 'PayPal REST SDK'),
  ('ucp', 'cost', 'per_transaction', 'PayPal standard fees'),
  ('ucp', 'cost', 'gas', 'N/A (PayPal-abstracted)'),
  ('ucp', 'cost', 'minimum_payment', '$0.01 (PayPal minimum)');

-- ── Partners ────────────────────────────────────────────────────────────────

CREATE TABLE protocol_partners (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  protocol_slug   TEXT NOT NULL REFERENCES protocols(slug),
  partner_name    TEXT NOT NULL,
  role            TEXT NOT NULL
);

INSERT INTO protocol_partners (protocol_slug, partner_name, role) VALUES
  ('x402', 'Coinbase', 'Protocol creator, CDP facilitator'),
  ('x402', 'Cloudflare', 'Agents SDK integration, Workers middleware'),
  ('x402', 'Stripe', 'Alternative facilitator (private preview)'),
  ('x402', 'Circle', 'USDC issuer, Nanopayments extension'),
  ('x402', 'Base', 'Primary settlement chain'),
  ('x402', 'Solana', 'Alternative settlement chain'),
  ('acp', 'Stripe', 'Protocol creator, facilitator, identity provider'),
  ('acp', 'Coinbase', 'On-chain settlement partner'),
  ('ap2', 'Google', 'Protocol creator, A2A framework'),
  ('ap2', 'Coinbase', 'x402 settlement extension partner'),
  ('ap2', 'Shopify', 'Merchant integration partner'),
  ('ucp', 'PayPal', 'Protocol creator, settlement provider'),
  ('ucp', 'Venmo', 'Consumer payment integration');

-- ── Indexes ─────────────────────────────────────────────────────────────────

CREATE INDEX idx_features_slug ON protocol_features(protocol_slug);
CREATE INDEX idx_partners_slug ON protocol_partners(protocol_slug);
