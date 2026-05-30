# uvenv

**conda-like named virtual environments for [uv](https://github.com/astral-sh/uv).**

`uv` is fast, but it ties each environment to a single project's `.venv`. It has
no notion of *named*, reusable environments. `uvenv` adds that thin layer:

- A central store of named envs in `~/.uv_venvs/<name>`.
- A project's `.venv` becomes a **symlink** into the store — so the (often
  multi-gigabyte, compiled) environment lives in exactly one place, is reusable
  across projects, and survives `rm -rf` of a project directory.
- Because `.venv` is a real symlink, **plain `uv` commands keep working** and
  transparently operate on the central env. No `uv` wrapper, no proxy.

```bash
cd ~/projects/finetune
uvenv save unsloth     # move ./.venv into the store, symlink it back
cd ~/projects/other
uvenv link unsloth     # reuse the same env here
uv run python train.py # plain uv — hits the shared env automatically
```

## Why

If your environments contain compiled wheels (PyTorch, flash-attn, bitsandbytes,
unsloth, …), rebuilding them is slow and painful. `uvenv` lets you build once,
name it, and reuse it everywhere — like a conda env, but backed by uv.

## Install

```bash
git clone https://github.com/anisiraj/uvenv.git
cd uvenv
./install.sh
exec $SHELL          # or: source ~/.bashrc
```

The installer copies `uvenv.sh` to `~/.uv_venvs/`, adds a `source` line to your
shell rc (`~/.bashrc` or `~/.zshrc`), and installs the man page to
`~/.local/share/man/man1`. It is idempotent.

### Requirements

- [uv](https://github.com/astral-sh/uv)
- bash or zsh (tab-completion is bash-only)

## Commands

| Command | Description |
|---|---|
| `uvenv create <name> [uv args]` | Build a stored env from `./pyproject.toml` (`uv sync`), or bare (`uv venv`) if none. Extra args pass through to uv. |
| `uvenv save <name>` | Move the current `./.venv` into the store, fix its baked-in paths, and replace `./.venv` with a symlink. No rebuild. |
| `uvenv load <name>` | Activate a stored env in the current shell (like `conda activate`). Aliases: `activate`, `use`. |
| `uvenv deactivate` | Deactivate the current env. |
| `uvenv link <name>` | Symlink `./.venv` to a stored env, to reuse it in another project. |
| `uvenv list` | List stored envs with on-disk sizes. |
| `uvenv path <name>` | Print a stored env's absolute path. |
| `uvenv rm <name>` | Delete a stored env (asks first). |
| `uvenv which` | Show the currently active env. |
| `uvenv help` | Usage summary. |

Full docs: `man uvenv`.

## How relocation works

A uv venv hardcodes absolute paths in its `bin/activate*` scripts and in console
script shebangs (e.g. `#!/abs/path/.venv/bin/python`). `uvenv save` moves the
directory into the store and rewrites those text files to the new path; the
interpreter and shared libraries are byte-identical and untouched. The result is
a fully working, relocated environment with no reinstall or recompile.

## Shared-environment semantics

A symlinked `.venv` is *shared*. Running `uv pip install` or `uv sync` from any
project that links the same env mutates it for **every** project linking it —
exactly like a named conda env. Use `uvenv create` to provision an isolated env
instead of sharing one. Because `uv sync` reconciles an env to the current
project's lockfile, only `link` an env into projects with compatible deps.

## Configuration

| Variable | Default | Meaning |
|---|---|---|
| `UV_VENV_HOME` | `~/.uv_venvs` | Where envs are stored. |

## Uninstall

```bash
rm ~/.uv_venvs/uvenv.sh ~/.local/share/man/man1/uvenv.1
# remove the `source .../uvenv.sh` line from ~/.bashrc or ~/.zshrc
# (your stored envs in ~/.uv_venvs/ are left untouched)
```

## License

MIT — see [LICENSE](LICENSE).
