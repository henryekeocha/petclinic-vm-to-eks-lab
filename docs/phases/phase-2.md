# Phase 2: Assessment: dependencies, config, state, risks

**Goal:** inventory before containers.
```bash
scripts/assess.sh            # read-only facts from all 4 VMs -> docs/assessment/raw/
scripts/verify/phase-2.sh
```
**Files to show:** `docs/assessment/dependency-map.md`, `config-inventory.md`, `state-inventory.md`, `risk-register.md`, plus `legacy/config-repo/application.yml` (the `mysql` profile with `localhost:3306 root/petclinic`, `prefer-ip-address`, `sql.init.mode: ALWAYS`).

**Checkpoint:** risk register complete; every risk mapped to the phase that fixes it.
