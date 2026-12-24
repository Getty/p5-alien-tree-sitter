# Alien::Tree::Sitter

Find or build a vendored [tree-sitter](https://tree-sitter.github.io/tree-sitter/)
C library (currently v0.20.8) for use by Perl modules that need to compile or
link against it.

## Synopsis

```perl
use Alien::Tree::Sitter;

# For XS consumers (compile a grammar against tree-sitter)
my $cflags = Alien::Tree::Sitter->cflags;
my $libs   = Alien::Tree::Sitter->libs;

my $ver = Alien::Tree::Sitter->version;   # 0.20.8
```

## Description

This Alien-style distribution vendors the tree-sitter C library so that Perl
modules can compile grammars against known headers.

It first checks whether a system `libtree-sitter` of the 0.20.x series, with
its header `tree_sitter/parser.h`, is available via `pkg-config`. If not, it builds tree-sitter from a bundled source tarball
(`share/tree-sitter-0.20.8.tar.gz`). No network access is required during
install.

### Why vendored at 0.20.8?

0.20.8 is the last release of the 0.20.x series, which still ships
`tree_sitter/parser.h` (the canonical header that upstream grammar
`parser.c` files `#include`). From 0.21.0 on `parser.h` is no longer installed,
and grammars written for 0.20.x still ship on CPAN (the most prominent example
being `tree-sitter-bash 0.20.5`). Vendoring 0.20.8 gives a grammar build the
headers of the series its `parser.c` is written for, whatever the host distro ships.
`Text::Treesitter::Bash` takes these headers only: the library it runs on comes
with [`Text::Treesitter`](https://metacpan.org/pod/Text::Treesitter), which asks
`pkg-config` for a system `libtree-sitter`.

## Installation

```bash
cpanm Alien::Tree::Sitter
```

Requires a C compiler. Unless `pkg-config tree-sitter` reports a 0.20.x
library that ships `tree_sitter/parser.h`, the module builds from the bundled
tarball using the single-translation-unit `src/lib.c`.

### Build dependencies (share install)

- C compiler (gcc / clang)
- `pkg-config` or `pkgconf` (system-library probe, and reading the flags of the
  share build)
- `ar` (static-archive creation)

## Methods

### `cflags`

String of C compiler flags (e.g. `-I/path/to/include`) suitable for
compiling a tree-sitter grammar against the vendored library.

### `libs`

String of linker flags (e.g. `-L/path/to/lib -ltree-sitter`) suitable for
linking against the vendored library.

### `libs_static`

Linker flags for static linking, as [Alien::Base](https://metacpan.org/pod/Alien::Base)
defines it. The share build installs only the static archive, so these name the
same library as `libs`.

### `version`

Vendored tree-sitter version (currently `0.20.8`).

## Used by

- [`Text::Treesitter::Bash`](https://metacpan.org/pod/Text::Treesitter::Bash)
  compiles its bash grammar against the headers named by `cflags`.

## See also

- [Alien::Build](https://metacpan.org/pod/Alien::Build)
- [Alien::Base](https://metacpan.org/pod/Alien::Base)
- [tree-sitter](https://tree-sitter.github.io/tree-sitter/)

## License

This software is copyright (c) 2026 by Torsten Raudssus.

This is free software; you can redistribute it and/or modify it under the
same terms as the Perl 5 programming language system itself.
