package Alien::Tree::Sitter;
# ABSTRACT: Build and provide access to a vendored tree-sitter C library
our $VERSION = '0.001';
use strict;
use warnings;
use base 'Alien::Base';

1;

__END__

=head1 NAME

Alien::Tree::Sitter - locate or build a vendored tree-sitter C library

=head1 SYNOPSIS

    use Alien::Tree::Sitter;

    my $cflags = Alien::Tree::Sitter->cflags;
    my $libs   = Alien::Tree::Sitter->libs;

=head1 DESCRIPTION

This distribution vendors the upstream L<tree-sitter|https://tree-sitter.github.io/tree-sitter/>
C library (currently v0.20.8) and provides it to other Perl modules that
need to compile or link against it. L<Text::Treesitter::Bash> compiles its
grammar against the headers named by L</cflags>.

The vendored source is F<share/tree-sitter-0.20.8.tar.gz>, the C sources of
the upstream library; the library is built from its F<tree-sitter/src/lib.c>
with the headers in F<tree-sitter/include>. The header
C<tree_sitter/parser.h> is the canonical entry point that grammar
F<parser.c> files include.

A system C<libtree-sitter> is used instead when C<pkg-config> reports a
version of the 0.20.x series and C<tree_sitter/parser.h> is on its include
path.

=head1 WHY

Debian and most Linux distros ship tree-sitter as C<libtree-sitter-dev>.
The header layout changes between releases: from 0.21.0 on C<parser.h> is no
longer installed, and grammar sources written for 0.20.x include it. Vendoring
gives a grammar build the headers of the 0.20 series whatever the distribution ships.
It does not provide the library of other modules: L<Text::Treesitter> asks
C<pkg-config> for a system C<libtree-sitter>, and L<Text::Treesitter::Bash>
takes only the headers from this distribution.

=head1 METHODS

=head2 cflags

Returns a string of C compiler flags (e.g. C<-I/path/to/include>) suitable
for compiling a tree-sitter grammar against the vendored library.

=head2 libs

Returns a string of linker flags (e.g. C<-L/path/to/lib -ltree-sitter>)
suitable for linking against the library.

=head2 libs_static

Returns the linker flags for static linking, as L<Alien::Base> defines it.
The share build installs only the static archive F<libtree-sitter.a>, so
these name the same library as L</libs>.

=head2 version

Returns the vendored tree-sitter version (currently C<0.20.8>).

=head1 SEE ALSO

L<Text::Treesitter::Bash>,
L<https://tree-sitter.github.io/tree-sitter/>.

=cut