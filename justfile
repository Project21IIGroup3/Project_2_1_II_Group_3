py := `[ -x .venv/bin/python ] && echo "$(pwd)/.venv/bin/python" || echo python3`
#ruff from the venv when it exists, else from PATH
ruff := `[ -x .venv/bin/ruff ] && echo "$(pwd)/.venv/bin/ruff" || echo ruff`

# run every test suite
default: test
test: py-test gui-test rust-test

check: py-lint rust-fmt rust-clippy gui-check test

# run the desktop app: sets up the venv, GUI deps and dist stub when missing, then starts the window (synthetic sweep, no camera needed)
run: py-ensure gui-install rust-stub
    cd GUI && pnpm tauri

py-setup:
    rm -rf .venv
    python3 -m venv .venv
    .venv/bin/pip install --upgrade pip
    .venv/bin/pip install -r FaceTracking/requirements.txt ruff

# ensure the venv and pinned deps exist, only installing when missing; recreates a broken venv (e.g. after a python upgrade)
py-ensure:
    @.venv/bin/python -c "" 2>/dev/null || (rm -rf .venv && python3 -m venv .venv)
    @.venv/bin/python -c "import importlib.util, sys; sys.exit(0 if all(importlib.util.find_spec(p) for p in ('mediapipe','cv2','websockets')) else 1)" || .venv/bin/pip install -r FaceTracking/requirements.txt
    @[ -x .venv/bin/ruff ] || .venv/bin/pip install ruff

py-deps:
    {{ py }} -m pip install -r FaceTracking/requirements.txt

py-test:
    {{ py }} -m unittest discover -s FaceTracking/tests -t FaceTracking -p "test_*.py" -v

py-lint:
    {{ ruff }} check FaceTracking/

py-lint-fix:
    {{ ruff }} check --fix FaceTracking/

bridge:
    cd FaceTracking && {{ py }} bridge.py

bridge-camera:
    cd FaceTracking && {{ py }} bridge.py --camera

#collect:
#    cd FaceTracking && timeout 30s {{py}} bridge.py --camera || true

gui-install:
    cd GUI && pnpm install

gui-dev:
    cd GUI && pnpm dev

gui-build:
    cd GUI && pnpm build

gui-test:
    cd GUI && pnpm test

gui-check:
    cd GUI && pnpm check

gui-tauri:
    cd GUI && pnpm tauri

# only create the stub when nothing is there, so a real gui-build output is kept
rust-stub:
    mkdir -p GUI/build
    @[ -f GUI/build/index.html ] || printf '<!doctype html><html><body></body></html>\n' > GUI/build/index.html

rust-test: rust-stub
    cd GUI/src-tauri && cargo test

rust-build: rust-stub
    cd GUI/src-tauri && cargo build

rust-fmt:
    cd GUI/src-tauri && cargo fmt --check

rust-fmt-fix:
    cd GUI/src-tauri && cargo fmt

rust-clippy: rust-stub
    cd GUI/src-tauri && cargo clippy --all-targets

clean:
    rm -rf GUI/build GUI/.svelte-kit FaceTracking/output.avi .ruff_cache
    find . -name __pycache__ -type d -prune -exec rm -rf {} +

clean-deps:
    rm -rf GUI/node_modules GUI/src-tauri/target

clean-all: clean clean-deps
    rm -rf .venv
