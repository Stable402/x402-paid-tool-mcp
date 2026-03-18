/**
 * x402-paid-tool-mcp — POC 2
 *
 * A Cloudflare Agent (Agents SDK) exposing MCP tools behind x402 micropayments.
 * AI agents call `getProtocolComparison` → get charged $0.01 per invocation →
 * settlement on Base Sepolia → structured protocol comparison returned from D1.
 *
 * Free tools: `listProtocols`, `getProtocol`
 * Paid tool:  `getProtocolComparison` ($0.01/call)
 */

import { McpAgent } from 'agents/mcp';
import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { withX402, type X402Config } from 'agents/x402';
import { z } from 'zod';

// ── x402 payment configuration ──────────────────────────────────────────────

const x402Config: X402Config = {
  network: 'eip155:84532', // Base Sepolia (CAIP-2)
  recipient: (globalThis as any).process?.env?.MCP_ADDRESS ?? '0x22F637cF55217cb00252dDCF0c61FC4EfC12682c',
  facilitator: { url: 'https://x402.org/facilitator' },
};

// ── Protocol data queries ───────────────────────────────────────────────────

async function listProtocols(db: D1Database): Promise<string[]> {
  const result = await db
    .prepare('SELECT slug FROM protocols ORDER BY slug')
    .all<{ slug: string }>();
  return result.results.map((r) => r.slug);
}

async function getProtocol(db: D1Database, slug: string) {
  const protocol = await db
    .prepare('SELECT * FROM protocols WHERE slug = ?')
    .bind(slug)
    .first();
  if (!protocol) return null;

  const features = await db
    .prepare('SELECT category, feature, value FROM protocol_features WHERE protocol_slug = ? ORDER BY category, feature')
    .bind(slug)
    .all();

  const partners = await db
    .prepare('SELECT partner_name, role FROM protocol_partners WHERE protocol_slug = ? ORDER BY partner_name')
    .bind(slug)
    .all();

  return { ...protocol, features: features.results, partners: partners.results };
}

async function compareProtocols(db: D1Database, slug1: string, slug2: string) {
  const [p1, p2] = await Promise.all([
    getProtocol(db, slug1),
    getProtocol(db, slug2),
  ]);

  if (!p1 || !p2) {
    const missing = [!p1 && slug1, !p2 && slug2].filter(Boolean).join(', ');
    return { error: `Protocol(s) not found: ${missing}` };
  }

  // Build feature comparison matrix
  const allCategories = new Set<string>();
  const allFeatures = new Map<string, { p1?: string; p2?: string }>();

  for (const f of (p1.features as any[])) {
    const key = `${f.category}::${f.feature}`;
    allCategories.add(f.category);
    allFeatures.set(key, { p1: f.value });
  }

  for (const f of (p2.features as any[])) {
    const key = `${f.category}::${f.feature}`;
    allCategories.add(f.category);
    const existing = allFeatures.get(key) ?? {};
    allFeatures.set(key, { ...existing, p2: f.value });
  }

  const comparison: Record<string, Record<string, { [key: string]: string | null }>> = {};
  for (const [key, vals] of allFeatures) {
    const [category, feature] = key.split('::');
    if (!comparison[category]) comparison[category] = {};
    comparison[category][feature] = {
      [slug1]: vals.p1 ?? null,
      [slug2]: vals.p2 ?? null,
    };
  }

  return {
    protocols: {
      [slug1]: { name: (p1 as any).name, description: (p1 as any).description, settlement_chain: (p1 as any).settlement_chain },
      [slug2]: { name: (p2 as any).name, description: (p2 as any).description, settlement_chain: (p2 as any).settlement_chain },
    },
    comparison,
    partners: {
      [slug1]: (p1.partners as any[]).map((p) => ({ name: p.partner_name, role: p.role })),
      [slug2]: (p2.partners as any[]).map((p) => ({ name: p.partner_name, role: p.role })),
    },
  };
}

// ── MCP Agent ───────────────────────────────────────────────────────────────

export class ProtocolMCP extends McpAgent<Env> {
  server = withX402(
    new McpServer({
      name: 'Stable402 Protocol Intelligence',
      version: '1.0.0',
    }),
    x402Config
  );

  async init() {
    // ── Free tool: list all protocols ──
    this.server.registerTool(
      'listProtocols',
      {
        description:
          'List all agentic payment protocols tracked by Stable402. Returns an array of protocol slugs.',
        inputSchema: {},
      },
      async () => {
        const protocols = await listProtocols(this.env.DB);
        return {
          content: [{ type: 'text', text: JSON.stringify(protocols, null, 2) }],
        };
      }
    );

    // ── Free tool: get single protocol details ──
    this.server.registerTool(
      'getProtocol',
      {
        description:
          'Get detailed information about a single agentic payment protocol, including features and ecosystem partners.',
        inputSchema: {
          slug: z
            .string()
            .describe('Protocol slug (e.g. "x402", "acp", "ap2", "ucp")'),
        },
      },
      async ({ slug }) => {
        const protocol = await getProtocol(this.env.DB, slug);
        if (!protocol) {
          return {
            content: [{ type: 'text', text: `Protocol "${slug}" not found.` }],
            isError: true,
          };
        }
        return {
          content: [{ type: 'text', text: JSON.stringify(protocol, null, 2) }],
        };
      }
    );

    // ── Paid tool: compare two protocols ($0.01) ──
    this.server.paidTool(
      'getProtocolComparison',
      'Compare two agentic payment protocols side by side. Returns a structured comparison matrix covering settlement, trust model, ecosystem partners, and feature differences. Costs $0.01 USDC per invocation.',
      0.01, // price in USD
      {
        protocol1: z
          .string()
          .describe('First protocol slug (e.g. "x402", "acp", "ap2", "ucp")'),
        protocol2: z
          .string()
          .describe('Second protocol slug (e.g. "x402", "acp", "ap2", "ucp")'),
      },
      {}, // annotations
      async ({ protocol1, protocol2 }) => {
        const result = await compareProtocols(this.env.DB, protocol1, protocol2);

        if ('error' in result) {
          return {
            content: [{ type: 'text', text: result.error }],
            isError: true,
          };
        }

        return {
          content: [{ type: 'text', text: JSON.stringify(result, null, 2) }],
        };
      }
    );
  }
}

// ── Worker fetch handler ────────────────────────────────────────────────────

export default ProtocolMCP.serve('/mcp', { binding: 'PROTOCOL_MCP' });
