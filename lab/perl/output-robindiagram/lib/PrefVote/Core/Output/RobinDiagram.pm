# PrefVote::Core::Output::RobinDiagram
# ABSTRACT: result output with additional round-robin diagram to go along with Margin-of-Victory table
# Copyright (c) 2026 by Ian Kluft
# Open Source license: Apache License 2.0 https://www.apache.org/licenses/LICENSE-2.0
#
# naming note: first thought was to shorten "round robin diagram" to "RRDiagram" for the class name.
# That was immediately deemed unacceptable. There is a common computer language syntax diagram called a
# "railroad diagram" which people would read into it before ever getting a chance to explain what it
# means in this case. Don't abbreviate it that way. So that's how this became a "robin diagram".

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
use PrefVote::Core::Output;

Readonly::Scalar my $DEFAULT_BGCOLOR => 'LightSlateGray';           # diagram background color
Readonly::Scalar my $SHAPE_SIZE => 2000;                            # diagram shape size
Readonly::Scalar my $MARGIN_SIZE => 100;                            # open space (room for titles) around diagram
Readonly::Scalar my $IMAGE_SIZE => $SHAPE_SIZE + 2 * $MARGIN_SIZE;  # image width & height dimensions
Readonly::Scalar my $SHAPE_RADIUS => $SHAPE_SIZE/2;                 # radius from center to vertex points
Readonly::Scalar my $OFFSET_RADIUS => .05;                          # fraction to reduce side lines for vertex circles
Readonly::Scalar my $DEFAULT_ROBIN_FILE => "robin_diagram.svg";     # default diagram file name
Readonly::Scalar my %BASE_COLOR_FACTOR => 0.3;                      # portion of base color to average with others
Readonly::Hash   my %COLOR => (
    base       => '#C0C0C0',  # gray base color averaged in with all others
    selected   => '#00FF00',  # green for selected choice(s)
    eliminated => '#FF0000',  # red for eliminated choice(s)
    rating     => {  # rating colors are 3 RGB sets defining 2 line segments start/mid/end in color coordinates
        support2 => [ qq( #00FF5F #00FF7F #5FFF7F ) ],  # spring green
        support1 => [ qq( #00FF7F #7FFF7F #7FFF00 ) ],  # light green
        support  => [ qq( #7FFF5F #7FFF00 #9FFF00 ) ],  # chartreuse
        neutral  => [ qq( #CFFF00 #FFFF00 #FFCF00 ) ],  # yellow
        oppose   => [ qq( #FF9F00 #FF7F00 #FF5F5F ) ],  # dark orange
        oppose1  => [ qq( #FF7F00 #FF7F7F #FF007F ) ],  # salmon
        oppose2  => [ qq( #FF005F #FF007F #FF5F7F ) ],  # deep pink
    },
);

# initialize diagram parameters
# steps: compute polygon vertices, calculate length of polygon sides, compute colors to represent candidates
sub init_diagram_params
{
    my ( $diagram, $result_data ) = @_;

    # compute coordinates of vertices
    $diagram->{center} = [ $SHAPE_SIZE/2, $SHAPE_SIZE/2 ];
    $diagram->{vertex} = [];
    foreach my $i ( 0 .. $diagram->{sides}-1 ) {
        my $angle_rad = -2 * pi / $diagram->{sides} * $i + pi;
        push @{$diagram->{vertex}}, [
            $SHAPE_RADIUS * cos( $angle_rad ) + $diagram->{center}[0] + $MARGIN_SIZE,
            $SHAPE_RADIUS * sin( $angle_rad ) + $diagram->{center}[1] + $MARGIN_SIZE
        ];
    }

    # calculate length of polygon sides
    $diagram->{side_length} = sqrt( ( $diagram->{vertex}[0][0] - $diagram->{vertex}[1][0] ) ** 2
        + ( $diagram->{vertex}[0][1] - $diagram->{vertex}[1][1] ) ** 2 );

    # select background color from configuration or default
    if ( __PACKAGE__->config_exists( "robin-diagram-bgcolor" )) {
        $diagram->{bgcolor} = __PACKAGE__->config( "robin-diagram-bgcolor" );
    } else {
        $diagram->{bgcolor} = $DEFAULT_BGCOLOR;
    }

    # compute colors to represent candidates based on rank and rating
    # label names are choice names, number of sides equals number of non-marker choices/candidates
    my $num_cand = $diagram->{sides};
    foreach my $cand ( @{$diagram->{labels}} ) {
        my $cand_result = $result_data->{choice_to_result}{$cand};
        # TODO
    }

    return;
}

# draw polygon for background color
sub draw_bg
{
    my ( $svg, $diagram ) = @_;

    # SVG group for base layer
    my $svg_group = $svg->group(
        id => "base",
    );

    # draw base polygon
    say STDERR "base x: ".join( ' ', map { $_->[0] } @{$diagram->{vertex}} );
    say STDERR "base y: ".join( ' ', map { $_->[1] } @{$diagram->{vertex}} );
    my $points = $svg_group->get_path(
        x => [ map { $_->[0] } @{$diagram->{vertex}} ],
        y => [ map { $_->[1] } @{$diagram->{vertex}} ],
        -type => 'polygon',
        -closed => 'true',
    );
    $svg_group->polygon(
        %$points,
        id => "base_poly",
        style => {
            fill => $diagram->{bgcolor},
            stroke => 'none',
        },
    );
    return;
}

# draw vertex circles
sub draw_vertex_circles
{
    my ( $svg, $diagram ) = @_;

    # SVG group for base layer
    my $svg_group = $svg->group(
        id => "vertex_circles",
    );

    # draw vertex circles
    for my $i ( 0 .. $diagram->{sides} - 1 ) {
        $svg_group->circle(
            cx => $diagram->{vertex}[$i][0],
            cy => $diagram->{vertex}[$i][1],
            r => $MARGIN_SIZE,
            id => "circle_$i",
            style => {
                fill => $diagram->{cand_color}[$i],
                stroke => 'none',
            }
        );
    }
    return;
}

# generate the "Robin Diagram" (round-robin pairwise comparison of choices) from the voting result data
# do_aux method is called by PrefVote::Core::Output::output() for each auxiliary formatter class
#
# Environment note: this is called from a function with STDOUT redirected to voting results. Do not interfere.
# Use config "output-dir" for directory path. This function must return the relative path to its output file.
sub do_aux
{
    my ( $class, $result_data ) = @_;

    # generate candidate names list
    my @candidates = PrefVote::Core::Output->candidates_list($result_data);

    # get list of non-marker candidates and use that for number of sides for polygon
    my @nonmarker_cand = grep { substr($_, 0, 1 ) ne "_" } @candidates;
    my $sides = scalar @nonmarker_cand;

    # initialize diagram parameters: compute polygon vertices
    my %diagram = (
        labels => \@nonmarker_cand,
        sides => $sides,
    );
    init_diagram_params( \%diagram, $result_data );

    # draw Robin Diagram
    my $svg = SVG->new( width => $IMAGE_SIZE, height => $IMAGE_SIZE );

    # draw polygon background
    draw_bg( $svg, \%diagram );

    # draw radiating arrows from each vertex to the others
    foreach my $from ( 0 .. $sides-1 ) {
        draw_at_vertex( $svg, \%diagram, $from );
    }
    draw_vertex_circles( $svg, \%diagram );

    # render to SVG file
    my $output_dir = PrefVote::Core::Output::get_output_dir();
    my $robin_diagram_path = $output_dir . '/'
        . ( __PACKAGE__->config_exists("robin_file") ? __PACKAGE__->config("robin_file") : $DEFAULT_ROBIN_FILE );
    open( my $robin_fh, ">", $robin_diagram_path )
        or PrefVote::Core::Exception->throw(
            description => "failed to open robin diagram $robin_diagram_path for output: $!" );
    say $robin_fh $svg->xmlify;
    close $robin_fh
        or PrefVote::Core::Exception->throw(
            description => "failed to close robin diagram $robin_diagram_path : $!" );

    return $robin_diagram_path;
}

1; 

__END__

# POD documentation
=encoding utf8

=head1 SYNOPSIS

This should not be called externally - use L<PrefVote::Core::Output>

=head1 DESCRIPTION

⛔ This is for PrefVote internal use only.

PrefVote::Core::Output::RobinDiagram is used by L<PrefVote::Core::Output> when RobinDiagram is selected as an auxiliary output format.

=head1 SEE ALSO

L<PrefVote::Core::Output>

L<https://github.com/ikluft/prefvote>

L<Template> - Perl Template Toolkit L<https://template-toolkit.org/>

=head1 BUGS AND LIMITATIONS

Please report bugs via GitHub at L<https://github.com/ikluft/prefvote/issues>

Patches and enhancements may be submitted via a pull request at L<https://github.com/ikluft/prefvote/pulls>

=cut


