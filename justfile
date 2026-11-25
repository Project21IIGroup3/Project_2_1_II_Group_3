py := `[ -x .venv/bin/python ] && echo "$(pwd)/.venv/bin/python" || echo python3`
#ruff from the venv when it exists, else from PATH
ruff := `[ -x .venv/bin/ruff ] && echo "$(pwd)/.venv/bin/ruff" || echo ruff`

#run every test suite
default: test
test: py-test gui-test rust-test

check: py-lint rust-fmt rust-clippy gui-check test

py-setup:
    python3 -m venv .venv
    .venv/bin/pip install --upgrade pip
    .venv/bin/pip install -r FaceTracking/requirements.txt ruff

py-deps:
    {{py}} -m pip install -r FaceTracking/requirements.txt

py-test:
    {{py}} -m unittest discover -s FaceTracking/tests -t FaceTracking -p "test_*.py" -v

py-lint:
    {{ruff}} check FaceTracking/

py-lint-fix:
    {{ruff}} check --fix FaceTracking/

bridge:
    cd FaceTracking && {{py}} bridge.py

bridge-camera:
    cd FaceTracking && {{py}} bridge.py --camera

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

rust-stub:
    mkdir -p GUI/build
    printf '<!doctype html><html><body></body></html>\n' > GUI/build/index.html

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
