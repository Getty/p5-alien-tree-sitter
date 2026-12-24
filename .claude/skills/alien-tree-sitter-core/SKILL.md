---
name: alien-tree-sitter-core
description: "Use when working on Alien::Tree::Sitter — the alienfile, the vendored tree-sitter 0.20.8 tarball, the libtree-sitter.a static build, or the cflags/libs/version this Alien exposes. Covers why 0.20.8, the staging hook before gather_share, and share-vs-system probing."
---

# Alien::Tree::Sitter — what this distribution actually decides

`Alien::Tree::Sitter` is a thin `Alien::Base` wrapper whose whole job is to hand a
**static `libtree-sitter.a` built from tree-sitter 0.20.8** — plus its headers — to
Perl consumers through the standard `cflags`/`libs`/`version` methods. The only known consumer is
`p5-text-treesitter-bash`, which takes `cflags` alone.

Generic alienfile / Alien::Base mechanics live in skill `perl-alien`; the XS/link side
in skill `perl-xs`. This skill is only the tree-sitter-specific invariants — read it
before touching `alienfile` or reasoning about why a consumer's link broke.

## Pinned at 0.20.8 on purpose — do not bump

0.20.8 is the **last release of the 0.20.x series**. That series still ships
`tree_sitter/parser.h` as a canonical header, and upstream grammar `parser.c` files
`#include <tree_sitter/parser.h>`. From 0.21.0 on `parser.h` is no
longer installed, and grammars written for 0.20.x still ship on CPAN (e.g. `tree-sitter-bash 0.20.5`). Bumping the vendored
version breaks every downstream grammar build that includes `parser.h`. A version change is a
maintainer decision with a downstream-grammar audit, never a routine update.

The version string `0.20.8` appears in three places that must agree: the tarball name
`share/tree-sitter-0.20.8.tar.gz`, `start_url`, and the `Version:` of the `.pc` the
share build writes.

The tarball is **repacked**: its `tree-sitter/{src,include}` and `LICENSE` are
byte-identical to `lib/src`, `lib/include` and `LICENSE` of the upstream tag v0.20.8,
and it adds an own `VERSION` file. Never patch the sources; a fix goes into the build
steps.

## share vs system

`plugin 'PkgConfig' => (pkg_name => 'tree-sitter', minimum_version => '0.20', max_version => '0.20.99')`
runs the probe: if the host has a `pkg-config`-visible
`libtree-sitter` of the 0.20.x series, the system path uses it and `share {}` is skipped.
An `around_hook` on `probe` then compiles `#include <tree_sitter/parser.h>` with the
pkg-config cflags; a library without that header fails the probe too. Keep `$@` clean
there, since Alien::Build reads it after the hook to decide whether the probe failed.
Otherwise the probe fails and `share {}` builds from the bundled tarball. No network is
ever needed — the source is vendored, fetched via `Fetch::Local`.

- **The window ends at 0.20.99 because 0.21.0 stopped installing `tree_sitter/parser.h`**
  (it moved to `lib/src/`; only `api.h` stays in `include/`). Grammar `parser.c` files for
  0.20.x include it, so a newer system library cannot serve them.
- **Debian bookworm's `libtree-sitter-dev` (0.20.7) ships a `.pc` that says `Version: 0.6.3`**,
  so the probe falls back to the share build there.
- **The share build ships its own `tree-sitter.pc`** (version 0.20.8, install prefix),
  as upstream's `make install` does. The plugin also registers a `gather_share` hook that
  runs pkg-config after the share build; without a vendored `.pc` it finds the *system*
  library and overwrites `cflags`/`libs`/`version`. `Core::Gather` puts
  `<stage>/lib/pkgconfig` on `PKG_CONFIG_PATH` only if that directory exists when the hook
  starts, so a Perl step at the end of `build []` writes the `.pc` before that hook starts.
- `t/01_basic.t` branches on `install_type`; `t/02_probe.t` pins the version window with
  fake `.pc` files.

## The build is one translation unit

The tarball's `tree-sitter/src/lib.c` `#include`-s every other `.c` in `src/`, so the build is a single
`cc` of `lib.c` into `libtree-sitter.o`, then `ar rcs lib/libtree-sitter.a`. Flags are
`-O2 -fPIC -std=c99`. `-fPIC` lets a consumer link the archive into a shared object.

## Staging and flags

The build has no install step, so `meta->before_hook(gather_share => ...)` mirrors
`include/`, `src/`, `lib/` and `LICENSE` into the stage. `cflags`/`libs`/`version` (and
the `_static` pair) come from the PkgConfig plugin's `gather_share` hook, which reads the
`tree-sitter.pc` the build wrote; values set on `runtime_prop` in a before_hook are
overwritten by it.

## The consumer contract

```perl
Alien::Tree::Sitter->cflags        # -I<prefix>/include
Alien::Tree::Sitter->libs          # -L<prefix>/lib -ltree-sitter
Alien::Tree::Sitter->libs_static   # linker flags, as Alien::Base defines it
Alien::Tree::Sitter->version       # 0.20.8
```

`lib/Alien/Tree/Sitter.pm` is `use parent 'Alien::Base'` plus POD — no logic; do not add
any. Anything a consumer needs comes from `runtime_prop`, filled from the `.pc`.

`t/01_basic.t` asserts the flags, the version and, for a share build, the installed
`.pc` and `LICENSE`. A change that breaks `cflags` breaks `p5-text-treesitter-bash`.

## Repo mechanics

- **An untracked file does not exist as far as dzil is concerned.** `Git::GatherDir`
  collects only what git knows about: a new file that was never `git add`-ed is skipped
  while gathering, so `prove` runs it and passes while the release tarball silently
  omits it. `git add` new files as soon as they exist.
- **`.claude/` is git-ignored except for a whitelist.** The root `.gitignore` ignores
  `.claude/*` and re-admits `settings.json`, `agents/`, `skills/`, `rules/` — a *new*
  directory under `.claude/` therefore stays invisible to git until it is whitelisted
  there. Verify with `git status --short` after creating one; the same applies to
  `.claude/worktrees/`, which is ignored explicitly.
- **Two kinds of skill live under `.claude/skills/`.** The ones `skilletor` installs
  (`skilletor status` lists them under *project scope*) carry a `.gitignore` holding `*`
  in their own directory — they are build artifacts, the next `skilletor sync` overwrites
  them, and editing one is forbidden. A repo-owned skill (tracked by git, no entry in
  `.claude/skilletor.json`) belongs to this repository: `alien-tree-sitter-core` is the
  only one here, and it is the file to extend when the rules grow too long.
