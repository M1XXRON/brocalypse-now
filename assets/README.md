# Game Assets Directory (`assets/`)

Binary game assets (~172 MB compressed: 2K pixel-art sprites, tilesets, parallax backgrounds, comic panels, fonts, 13 music tracks, 76 SFX, and 191 voiceover clips) are stored in the GitHub Release asset archive rather than tracked directly in Git, keeping `git clone` fast (~2.5 MB) without hitting GitHub LFS monthly bandwidth quotas.

## Fetching Assets for Local Builds

Run the cross-platform fetch script once after cloning:

- **macOS / Linux:**
  ```bash
  ./scripts/fetch_assets.sh
  ```
- **Windows (PowerShell):**
  ```powershell
  .\scripts\fetch_assets.ps1
  ```

Both scripts download `brocalypse-assets-v1.0.0.tar.gz` from [GitHub Releases](https://github.com/M1XXRON/brocalypse-now/releases/tag/v1.0.0), verify its SHA-256 checksum, and unpack it directly into `assets/`.

See [assets/audio/README.md](audio/README.md) for the exact audio directory breakdown.
