# Clean-env Godot runtime proof path (harnesses)

Purpose: run Godot headless harnesses in a reproducible way when the normal shell
environment breaks the Godot binary. This is a host/toolchain note, not a parse gate.

## Observed failure (this host, 2027-01-01)

Binary: `~/.nix-profile/bin/godot` (`4.7.1.stable.nixpkgs.a13da4feb`).

Under the normal interactive environment, `godot --version` failed to start:

- `libm.so.6: version 'GLIBC_2.43' not found` required by
  `/nix/store/...-libopus-1.6.1/lib/libopus.so.0`
- `libm.so.6: version 'GLIBC_2.43' not found` required by
  `/nix/store/...-lame-4.0-lib/lib/libmp3lame.so.0`

Observed environment factor: `NIX_LD_LIBRARY_PATH` was set and the Godot closure
resolved mixed nix-store libraries. The exact failing libraries may differ on
another host; the symptom is the same class: Godot cannot start before project code runs.

## Clean-env proof (verified)

A minimal clean environment let the same binary report its version:

```bash
env -i HOME="$HOME" PATH="$HOME/.nix-profile/bin:/run/current-system/sw/bin:/usr/bin:/bin" \
  "$(command -v godot)" --version
# => 4.7.1.stable.nixpkgs.a13da4feb
```

This proves the binary and runtime closure can start. It does not prove project
import/parse; use the normal verify gate for that.

## Harness run path (clean env + lock)

Run Godot through the repo lock wrapper (required; `.godot/` cache is shared).
Do not wrap the wrapper in a short `timeout` (it waits on the lock).

```bash
# From repo root. Keep env minimal; add only vars you need (e.g. DISPLAY for GPU runs).
# Include the directory that contains the Godot binary on PATH (or set GODOT_BIN).
env -i HOME="$HOME" PATH="$HOME/.nix-profile/bin:/run/current-system/sw/bin:/usr/bin:/bin" \
  tools/godot-lock.sh --headless --path . --script res://addons/cabra.lat_shooters/test/validate_assets.gd
```

If you need a specific binary:

```bash
env -i HOME="$HOME" PATH="/run/current-system/sw/bin:/usr/bin:/bin" \
  GODOT_BIN=/absolute/path/to/godot \
  tools/godot-lock.sh --headless --path . --script res://path/to/harness.gd
```

For GPU/visible proof runs, preserve the display vars required by the run
(`DISPLAY`, X authority) and still avoid unrelated LD/Nix library injection.
The AGENTS golden command for invisible GPU capture is:

```bash
DISPLAY=:99 nix shell nixpkgs#virtualgl -c vglrun -d :0 \
  godot --path . --resolution 1280x720 --script <SceneTree-runner>
```

## Caveats

- `godot --headless --path . --import` is **not** a parse gate. It can exit 0 on
  broken scripts. The parse gate is `check_scripts.gd` via `tools/verify-all.mjs`.
- Run direct Godot through `tools/godot-lock.sh` (same per-repo lock as verify-all).
  Use `--clean-tmp` if leftover 0-byte `.godot/imported/*.tmp` files are present.
- Do not wrap `tools/godot-lock.sh` in a short `timeout`; lock wait (`flock -w 900`)
  would look like a harness failure (exit 124).
- If the clean env still fails, the failure is a real runtime/toolchain problem.
  Report it with the exact command and stderr; do not invent a passing result.
