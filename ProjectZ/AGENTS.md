# Project Z

- Work inside ProjectZ, independent of the place one directory above. Read docs/PROGRESS.md, NEXT_TASKS.md and KNOWN_ISSUES.md, then git status and scoped diffs on resume.
- Keep runtime self-contained in Rojo. Use shared config for variations. The server owns saves, inventory, physics, timing, validation and rewards. No external or client-provided code, no private asset IDs, no real purchases, no automatic publishing.
- Use small semantic queries with Serena (Luau) or rg. Keep generated places, caches and tool installations outside version control.
- Run tools/check.sh in ProjectZ. Update relevant memory and tests, record what was actually tested and commit each complete phase. Engine-only checks stay pending until run in Studio.
- Before a usage limit or interruption checkpoint the current subphase in Git, update docs/NEXT_TASKS.md and record unverified changes. Resume the latest checkpoint without starting over.
