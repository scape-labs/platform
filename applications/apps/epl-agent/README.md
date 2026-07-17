# epl-agent

Single-container Hermes-based agent for Fantasy Premier League management
and Arsenal banter on WhatsApp. Runs as a `StatefulSet` (replicas=1) in the
shared `ai-agents` namespace with a 5Gi RWO PVC mounted at `/opt/data` (the
Hermes `HERMES_HOME`).

Source code: https://github.com/scape-labs/epl-agent

## Architecture

One container. Hermes (`nousresearch/hermes-agent`) is PID 1 and provides
the WhatsApp client (Baileys), cron scheduler, persistent memory, persona,
and MCP host. Our own TypeScript code is registered as a stdio MCP server
(`epl.*` tools) that Hermes spawns and calls. No public ingress in v1 —
WhatsApp is the only inbound surface, and it's handled by Hermes' built-in
adapter, not by k8s networking.

## Bootstrap (one-time)

1. Create the shared namespace (idempotent):

   ```sh
   kubectl create namespace ai-agents
   ```

2. Create the `epl-agent-secrets` Secret out-of-band (not committed to git):

   ```sh
   kubectl -n ai-agents create secret generic epl-agent-secrets \
     --from-literal=ANTHROPIC_API_KEY=sk-ant-... \
     --from-literal=OPENAI_API_KEY=sk-... \
     --from-literal=FPL_MANAGER_ID=12345 \
     --from-literal=YOUR_WA_JID=15551234567@s.whatsapp.net \
     --from-literal=FAMILY_GROUP_JID=...@g.us \
     --from-literal=WHATSAPP_ENABLED=true \
     --from-literal=WHATSAPP_ALLOWED_USERS=15551234567,15557654321
   ```

3. The ArgoCD ApplicationSet picks up `applications/apps/epl-agent/production/`
   and creates the `epl-agent-production` Application, which deploys the
   StatefulSet, PDB, and ServiceAccount.

## Required Secret keys

`ANTHROPIC_API_KEY` (or `OPENROUTER_API_KEY`), `OPENAI_API_KEY`, `FPL_MANAGER_ID`,
`YOUR_WA_JID`, `FAMILY_GROUP_JID`, `WHATSAPP_ENABLED`, `WHATSAPP_ALLOWED_USERS`.

Optional, for later phases: `FOOTBALL_DATA_KEY`, `API_FOOTBALL_KEY`, `IMGFLIP_USER`,
`IMGFLIP_PASS`, `TENOR_KEY`.

## WhatsApp pairing

Hermes uses Baileys-style QR pairing. Run interactively in the pod:

```sh
kubectl -n ai-agents exec -it epl-agent-0 -- hermes whatsapp
```

Scan the QR code from a phone that has WhatsApp registered to the agent's
phone number. The session persists at `/opt/data/auth/` on the PVC. **Snapshot
the PVC after first successful pairing** — losing the session means re-pairing,
which means the registered phone needs to scan again.

## Future hardening

- **NetworkPolicy**: deny-all egress except DNS, Anthropic/OpenAI, FPL, WhatsApp,
  and (later) stats/meme providers.
- **Health probes**: switch from `exec test -w /opt/data` to a real HTTP probe
  once we know which port and path Hermes' gateway exposes.
- **Resource sizing**: 1Gi req / 2Gi limit is a starting guess for the Hermes
  image (~2.6GB). Tune after running for a week.
- **Public ingress**: re-add only if a public webhook becomes necessary
  (currently nothing is publicly exposed).
