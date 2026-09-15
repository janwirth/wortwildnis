# Anti-scraper tarpit (miasma) — plan, not yet implemented

**Trigger:** SG (Singapore) visitor traffic overrepresented in stats — likely AI
crawlers on AWS/GCP `ap-southeast-1`, not real users.

**Tool:** [austinweeks/miasma](https://hub.docker.com/r/austinweeks/miasma) —
Rust tarpit. Serves infinite poisoned/garbage pages with self-referential
links to waste scraper compute. Non-destructive, only affects requests
hitting our own server. Source: https://github.com/austin-weeks/miasma

## Do not gate on geography alone
SG traffic is a mix of real crawler infra and real users (VPNs, mobile
carriers, SG CDN edges). Geo-blocking would nuke real visitors along with
bots. Gate on bot signal instead:
- Known AI-crawler User-Agents (GPTBot, CCBot, ClaudeBot, Bytespider,
  Amazonbot, ImagesiftBot, ...)
- `robots.txt` honeypot path — compliant bots skip it, non-compliant bots
  walk into the trap.
- Geo/ASN only as an extra signal layered on top, never the sole trigger.

## Deployment: Dokploy (Traefik-based)
Repo has no `docker-compose.yml` — deployed as a single Dokploy
"Application" from the `Dockerfile`, so use **Option B**.

### Option A — if ever moved to a Dokploy Compose project
```yaml
services:
  miasma:
    image: austinweeks/miasma:latest
    command: ["--link-prefix", "/naughty-bots/", "--max-in-flight", "30"]
    networks:
      - dokploy-network
    labels:
      - traefik.enable=true
      - traefik.http.routers.miasma.rule=Host(`wortwildnis.de`) && (PathPrefix(`/naughty-bots`) || HeaderRegexp(`User-Agent`, `(?i)(GPTBot|CCBot|ClaudeBot|Bytespider|Amazonbot|ImagesiftBot)`))
      - traefik.http.routers.miasma.priority=100
      - traefik.http.routers.miasma.entrypoints=websecure
      - traefik.http.routers.miasma.tls.certresolver=letsencrypt
      - traefik.http.services.miasma.loadbalancer.server.port=9999

networks:
  dokploy-network:
    external: true
```
Confirm actual network name with `docker network ls` on the host — Dokploy
default is usually `dokploy-network`.

### Option B — current setup, single Dokploy Application (use this)
1. New Application → Docker Image → `austinweeks/miasma:latest`.
2. Start command / args: `--link-prefix /naughty-bots/ --max-in-flight 30`.
3. Advanced tab → Custom Labels → same `traefik.http.routers.miasma.*`
   labels as Option A.
4. Same domain (`wortwildnis.de`) as the main app, router priority `100` so
   it beats the app's default (auto-generated, lower priority) router.

### App-side
- `robots.txt`: `Disallow: /naughty-bots/`
- One hidden link (`display:none`, `rel=nofollow`) in the Phoenix layout
  pointing to `/naughty-bots/` — invisible to real users, only followed by
  bots that ignore both CSS and robots.txt.

## Skipped for now
IP/ASN scoring, rate-limiting rules — add only if UA + honeypot misses too
many bots in practice.
