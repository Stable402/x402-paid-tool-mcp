import type { ProtocolMCP } from './server';

interface Env {
  /** Wallet address receiving x402 payments */
  MCP_ADDRESS: string;
  /** D1 database with protocol comparison data */
  DB: D1Database;
  /** Durable Object namespace for the MCP server */
  PROTOCOL_MCP: DurableObjectNamespace<ProtocolMCP>;
}
