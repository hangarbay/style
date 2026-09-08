# hangarbay/style — Design Tokens

**Thesis:** One token source of truth, emitted to every surface Hangarbay ships: web apps, technical briefs, alert emails, CLI/MCP output, and brand voice. Tokens only — zero UI components, ever. MIT-licensed as the open design-language asset.

## Context

- Modeled on Catppuccin: one schema, many surfaces. Tooled with W3C Design Tokens format + Style Dictionary (or Cobalt) as the emitter build.
- The brief emitter (`brief.css`) is the existing house style from the flight-plan series: Saira Condensed 700 display, IBM Plex Sans body, IBM Plex Mono labels, slate-blue neutrals with deck-amber accent, dark masthead with amber rule, full light/dark token sets.
- Hard border: this repo ships data primitives (JSON/CSS/ANSI) only. If CampDeck needs a button, CampDeck builds the button styled with imported tokens. No component library, no dependency-matching hell.

## Repository structure

```
style/
├── tokens/             source of truth, W3C Design Tokens format (JSON)
│   ├── color.json      slate neutrals + deck-amber scale, light/dark, semantic aliases (--ok/--warn/--crit)
│   ├── type.json       Saira Condensed 700 display, IBM Plex Sans body, IBM Plex Mono labels; scale + weights
│   ├── space.json      spacing scale, radii, shadows, motion
│   └── semantic.json   role → token mapping (surface, ink, rule, accent...)
├── src/                Style Dictionary build config (emitters)
├── dist/               generated artifacts (checked in or built in CI)
├── LICENSE             MIT
└── PLAN.md
```

## Emitters

| Surface | Output | Consumer |
|---|---|---|
| Web apps | `web.css` (CSS variables, light/dark) | campdeck, airfoil marketplace |
| Technical briefs | `brief.css` (the house-style sheet) | flight-plan artifacts |
| Alert emails | `email.css` (inline-safe palette + contrast-safe) | campdeck alerts |
| CLI / MCP output | `cli.ansi` (ANSI 256 + truecolor) | airfoil CLI, SDK, MCP logs |
| Brand voice | `brand.md` (voice, logo rules, MCP tool-description style) | docs, agents |

## Phases

1. **Tokens + build.** Author `tokens/*.json` from the existing house-style values (deck `#10151C`, amber `#FFB000` dark / `#9A6200` light, IBM Plex + Saira type), wire Style Dictionary. Ship: `dist/web.css` generated and usable.
2. **brief.css emitter.** Port the flight-plan house-style.css onto the tokens (semantic tokens, not hardcoded hex). Ship: a brief renders identically via generated CSS.
3. **cli.ansi + email.css.** Terminal theme (kernel CLI, SDK output, MCP server logs) and email-safe palette with contrast checks. Ship: both artifacts generated.
4. **brand.md.** Voice, logo, and agent-facing conventions (MCP tool descriptions, naming). Ship: documented brand.
5. **Adoption.** Wire tokens into campdeck and airfoil; delete hand-rolled CSS where tokens exist. Ship: no hardcoded hex in Hangarbay web surfaces.

## Hazards

- **HIGH — Component creep:** the repo dies the day a UI component lands. CI rule: PRs touching anything but tokens/src/dist are rejected.
- **MED — Token name drift:** align names with Carbon/IBM conventions where sensible; semantic aliases over raw values everywhere.
- **MED — Contrast regressions:** `--accent-ink` on `--accent-bg` must hold AA in both themes; CI contrast check on color.json.
- **LOW — Emitter rot:** a surface nobody consumes gets deleted. Only keep emitters with a live consumer.

## Provenance

Authored 2026-09-08 from the flight-plan house style (`reference/house-style.css`, verified in this repo's lineage) and design decisions confirmed via Gemini research pass. **Verified:** existing house-style values and structure. **Not verified:** W3C Design Tokens toolchain choice (Style Dictionary vs Cobalt) — phase 1 picks one by spike.
