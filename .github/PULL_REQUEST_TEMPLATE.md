## Summary
<!-- Briefly describe what this PR changes and why -->

## Verification Checklist
- [ ] `odin test src` (or `odin test src -define:RAYLIB_SHARED=true` on Windows) passes **19/19** with **0 memory leaks**
- [ ] `odin check src -target:windows_amd64` passes with 0 errors
- [ ] `odin check src -target:linux_amd64` passes with 0 errors
- [ ] Verified in-game or via `./brocalypse_now --benchmark`
- [ ] No scratch/temporary/audition files added to `assets/`
