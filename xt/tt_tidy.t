#!/usr/bin/perl

# This file is part of Koha.
#
# Koha is free software; you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by
# the Free Software Foundation; either version 3 of the License, or
# (at your option) any later version.
#
# Koha is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with Koha; if not, see <https://www.gnu.org/licenses>.

use Modern::Perl;
use File::Copy  qw( copy );
use File::Slurp qw( read_file write_file );
use File::Temp;
use Test::More;
use Test::NoWarnings;
use Parallel::ForkManager;
use Sys::CPU;

use Koha::Devel::Files;
use Koha::Devel::Prettier qw( revert_prettier_substitutions );

my $dev_files = Koha::Devel::Files->new( { context => 'tidy' } );
my @tt_files  = $dev_files->ls_tt_files;

my $ncpu = $ENV{KOHA_PROVE_CPUS} || Sys::CPU::cpu_count();

plan tests => scalar(@tt_files) + 1;

my @batches;
push @{ $batches[ $_ % $ncpu ] }, $tt_files[$_] for 0 .. $#tt_files;

my %is_tidy;
my $pm = Parallel::ForkManager->new($ncpu);
$pm->set_waitpid_blocking_sleep(0);
$pm->run_on_finish(
    sub {
        my ( $pid, $exit_code, $ident, $exit_signal, $core_dump, $results ) = @_;
        return unless $results;
        %is_tidy = ( %is_tidy, %$results );
    }
);

foreach my $batch (@batches) {
    $pm->start and next;
    $pm->finish( 0, check_batch(@$batch) || check_one_by_one(@$batch) );
}

$pm->wait_all_children;

ok( $is_tidy{$_}, "$_ should be kept tidy" ) for @tt_files;

sub check_batch {
    my (@files) = @_;

    my $dir     = File::Temp->newdir( 'tt_tidy_XXXXXX', DIR => '.' );
    my %results = map { $_ => 1 } @files;
    my %copies;
    foreach my $file ( grep { -s $_ } @files ) {
        $copies{$file} = sprintf '%s/%s.tt', $dir, scalar keys %copies;
        copy( $file, $copies{$file} ) or die "Cannot copy $file: $!";
    }
    return \%results unless %copies;

    for my $pass ( 1 .. 2 ) {
        my $paths = join ' ', values %copies;
        qx{yarn --silent run prettier --write $paths 2>&1};
        return if $?;

        write_file( $_, revert_prettier_substitutions( scalar read_file($_) ) ) for values %copies;
    }

    $results{$_} = read_file($_) eq read_file( $copies{$_} ) ? 1 : 0 for keys %copies;
    return \%results;
}

sub check_one_by_one {
    my (@files) = @_;

    my %results;
    foreach my $file (@files) {
        my $tidy = -s $file ? qx{perl misc/devel/tidy.pl --silent --no-write $file} : '';
        $results{$file} = read_file($file) eq $tidy ? 1 : 0;
    }
    return \%results;
}
