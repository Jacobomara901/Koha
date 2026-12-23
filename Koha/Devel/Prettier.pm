package Koha::Devel::Prettier;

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

use Exporter qw( import );

our @EXPORT_OK = qw( revert_prettier_substitutions );

=head1 NAME

Koha::Devel::Prettier - Helpers for the output of Prettier on Template Toolkit files

=head1 SYNOPSIS

    use Koha::Devel::Prettier qw( revert_prettier_substitutions );

    $content = revert_prettier_substitutions($content);

=head1 FUNCTIONS

=head2 revert_prettier_substitutions

    my $content = revert_prettier_substitutions($content);

Reverts the substitutions done by the Template Toolkit plugin of Prettier, and returns the corrected content.

=cut

sub revert_prettier_substitutions {
    my ($content) = @_;

    $content =~ s#<!--</head>-->#</head>#g;
    $content =~ s#<!--<body(.*)-->#<body$1#g;
    $content =~ s#<!--</body>-->#</body>#g;
    $content =~ s#\n*( *)(<script\b[^>]*>)\n*#\n$1$2\n#g;
    $content =~ s#\n*( *)</script>\n*#\n$1</script>\n#g;
    $content =~ s#(\[%\s*SWITCH[^\]]*\]\n)\n#$1#g;

    return $content;
}

1;
