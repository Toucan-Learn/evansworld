# Evansworld

Evan’s Universe: an interactive pixel-galaxy homepage with games.

## Play

The default sky uses ocean blue, sea green and sunlit sand colours. Move a mouse or draw on the sky to sweep a broad swash through the pixels. Click or tap for a ripple; each burst keeps its own position and lifetime, so new bursts do not reset existing rings. Use **Colour** to change the swash colour, **Star burst** for a larger ripple, and **Calm mode** to stop the sky. Keyboard users can focus the galaxy, paint with the arrow keys and trigger a burst with Space or Enter. System reduced-motion preferences are respected.

Use the **Sky** selector to choose **Earth sky** (the animated background) or **Pixel sky** (the exact pixel artwork and colour treatment shown during loading). Both support swashes, overlapping ripples and Calm mode. The original loading artwork is preserved in `assets/loading-pixel-sky.png`; its hash and colour recipe are recorded in `assets/LOADING-SKY-PRESET.md`.

The sky-preset preference is saved locally in the browser.

The homepage fits the current viewport without scrolling. The layout keeps the sky controls visible, adapts for phones in landscape, and reduces decorative text on short screens. Every ripple travels through the farthest corner before fading; its lifetime follows the viewport size and the point where it began.

**Evan’s drawing** has directional swashes and its own extreme, elastic rings: a broad wobbling wavefront stretches and folds the artwork, then pulls it back. Move the mouse or a finger to bend the artwork, click/tap or press **Mega wave** for overlapping rings, or focus the drawing and use the arrow keys and Space. The original image, colours and centred framing are retained; Calm mode restores the still artwork. Pixel sky keeps its gentler waves. Both presets distort the actual image in the software fallback when WebGL is unavailable.

## Development

Requires Node.js 22.13 or newer and pnpm.

1. Run `pnpm install --frozen-lockfile`.
2. Run `pnpm dev` to preview, or `pnpm build:pages` to build the live site.
3. Commit the updated source and generated `docs/` output together, then push `main`.

Run `pnpm test` to check the games, overlapping burst lifetimes and rapid input. `pnpm build` runs the TypeScript check and production build; `pnpm build:pages` also regenerates `docs/`.

For browser QA, run `PLAYWRIGHT_MODULE="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright/index.mjs" node scripts/check-layout.mjs` with a working Chrome or Playwright browser. This checks the generated site at 1440×750, 390×844 and 844×390 in light and dark modes, saves screenshots in a temporary folder, and blocks external requests. It checks control visibility, game launchers, sky persistence and silent sky interactions. The existing Google Fonts import and inline game code predate this update; strict CSP compatibility remains unresolved.

## Logo

The Mike Tyson pixel portrait is the site brand mark and favicon. The transparent original and exact generation prompt are preserved in `assets/evan-tyson-logo-v1.png` and `assets/TYSON-LOGO-SOURCE.md`.

## Sources

The original repository README was the starting point. The working homepage comes from the isolated draft created for this project. The existing galaxy shader, noise and fallback image were reused. Original galaxy attribution is preserved in `assets/GALAXY-SOURCE.md`. No other learner’s writing or records are included.

## Hosting and checks

The active repository is `Toucan-Learn/evansworld`. GitHub Pages serves the generated `docs/` directory from `main`. Publishing uses GitHub’s branch-based Pages build and does not require a separate workflow token. Treat `docs/` as generated output; edit `src/`, `components/`, assets or data, then run `pnpm build:pages`.

Account-specific Sites configuration remains local and is not part of this GitHub Pages release.

The optional `configure_galaxy` WebMCP tool is feature-detected; a supported validation context was unavailable.

## Games

The top Games tab has one compact **Bag Bashers** launcher. Inside the game, choose **Mike Tyson** or **Chicken Boss**, each with five levels and its own saved progress. The galaxy and selected sky stay mounted while switching tabs. Choose a game to play inside the site; use **← Games** to return.

Edit game levels and balance in `public/games/bag-bashers/js/config.js`, boss behaviour/art in `js/chicken.js`, and shop/save behaviour in `js/save-shop.js`. Run `pnpm test` and `pnpm build:pages`, then publish the source and generated `docs/` together.

Burj Ascent is edited in the sibling `../burj-ascent` canonical Godot project. `build:pages` synchronizes its prepared `dist/` via `scripts/sync-burj-ascent.mjs`; when that project is absent, the committed browser copy remains usable. The game project's publication instructions and helper publish subsequent updates here as part of its normal release workflow.
