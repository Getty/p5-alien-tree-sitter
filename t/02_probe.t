#!/usr/bin/env perl
use Test2::V0;
use Alien::Build;
use Capture::Tiny qw( capture_merged );
use File::Temp qw( tempdir );
use Path::Tiny qw( path );

# The alienfile prefers a system libtree-sitter only inside the 0.20.x series:
# from 0.21.0 on tree_sitter/parser.h is no longer installed, which grammars
# targeting 0.20.x need. Probe against fake .pc files to pin that down without
# a real system library.

local $ENV{ALIEN_INSTALL_TYPE};
delete $ENV{ALIEN_INSTALL_TYPE};
delete local $ENV{PKG_CONFIG_PATH};

# A fake system install: the .pc of the given version and, unless told
# otherwise, the header tree_sitter/parser.h on its include path.
my $probe_log;
my $probe_type = sub {
  my ( $version, %args ) = @_;
  my $dir = path( tempdir( CLEANUP => 1 ) );
  my $include = $dir->child('include', 'tree_sitter');
  $include->mkpath;
  $include->child('api.h')->spew("/* fake */\n");
  $include->child('parser.h')->spew("/* fake */\n")
    unless $args{no_parser_h};
  $dir->child('tree-sitter.pc')->spew(<<"PC");
prefix=$dir
includedir=\${prefix}/include
libdir=\${prefix}/lib

Name: tree-sitter
Description: fake tree-sitter for the probe test
Version: $version
Libs: -L\${libdir} -ltree-sitter
Cflags: -I\${includedir}
PC
  local $ENV{PKG_CONFIG_PATH} = "$dir";
  local $ENV{PKG_CONFIG_LIBDIR} = "$dir";
  # The probe logs, and a rejected library may print a compiler error:
  # keep both out of the test output.
  my $type;
  $probe_log = capture_merged {
    my $build = Alien::Build->load('alienfile');
    $build->load_requires('configure');
    $build->load_requires('any');
    $type = $build->probe;
  };
  return $type;
};

is( $probe_type->('0.20.7'), 'system', 'system 0.20.7 is accepted' );
is( $probe_type->('0.20.8'), 'system', 'system 0.20.8 is accepted' );
is( $probe_type->('0.20.8', no_parser_h => 1), 'share',
  'system 0.20.8 without tree_sitter/parser.h falls back to share' );
like( $probe_log, qr/parser\.h/, 'and it is the missing header that rejects it' );
is( $probe_type->('0.6.3'),  'share',  'system 0.6.3 is too old, falls back to share' );
is( $probe_type->('0.21.0'), 'share',  'system 0.21.0 is too new, falls back to share' );
is( $probe_type->('0.22.6'), 'share',  'system 0.22.6 is too new, falls back to share' );
is( $probe_type->('0.25.0'), 'share',  'system 0.25.0 is too new, falls back to share' );

done_testing;
