# PrefVote::Core::Output::RobinDiagram
# ABSTRACT: result output with additional round-robin diagram to go along with Margin-of-Victory table
# Copyright (c) 2026 by Ian Kluft
# Open Source license: Apache License 2.0 https://www.apache.org/licenses/LICENSE-2.0

# pragmas to silence some warnings from Perl::Critic
## no critic (Modules::RequireExplicitPackage)
# This solves a catch-22 where parts of Perl::Critic want both package and use-strict to be first
use strict;
use warnings;
## use critic (Modules::RequireExplicitPackage)

package PrefVote::Core::Output::RobinDiagram;

use utf8;
use autodie;
use feature   qw(say);
use parent    qw(PrefVote);
use Carp      qw(croak);
use Readonly;
use SVG;
use Math::Trig;

# constants
Readonly::Array my @FG_COLORS => (
    'blue',
    'green',
    'red',
    'yellow',
    'magenta',
    'orange',
    'cyan',
    'teal',
);
Readonly::Array my @BG_COLORS => (
    '#8797A7',
    '#7F8F9F',
    '#677787',
    '#4F5F6F',
    '#374757',
);
Readonly::Scalar my $SHAPE_SIZE => 2000;
Readonly::Scalar my $MARGIN_SIZE => 100;
Readonly::Scalar my $IMAGE_SIZE => $SHAPE_SIZE + 2 * $MARGIN_SIZE;
Readonly::Scalar my $SHAPE_RADIUS => $SHAPE_SIZE/2;
Readonly::Scalar my $OFFSET_RADIUS => .05;

1; 

__END__

# POD documentation
=encoding utf8

=head1 SYNOPSIS

This should not be called externally - use L<PrefVote::Core::Output>

=head1 DESCRIPTION

⛔ This is for PrefVote internal use only.

PrefVote::Core::Output::RobinDiagram is used by L<PrefVote::Core::Output> when RobinDiagram is selected as the output format.
It provides functions for formatting output via Perl's Template Toolkit.

=head1 SEE ALSO

L<PrefVote::Core::Output>

L<https://github.com/ikluft/prefvote>

L<Template> - Perl Template Toolkit L<https://template-toolkit.org/>

=head1 BUGS AND LIMITATIONS

Please report bugs via GitHub at L<https://github.com/ikluft/prefvote/issues>

Patches and enhancements may be submitted via a pull request at L<https://github.com/ikluft/prefvote/pulls>

=cut


