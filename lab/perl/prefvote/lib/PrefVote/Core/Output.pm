# PrefVote::Core::Output
# ABSTRACT: output formatting base class for PrefVote
# derived from Vote::STV by Ian Kluft
# Copyright (c) 1998-2026 by Ian Kluft
# Open Source license: Apache License 2.0 https://www.apache.org/licenses/LICENSE-2.0

# pragmas to silence some warnings from Perl::Critic
## no critic (Modules::RequireExplicitPackage)
# This solves a catch-22 where parts of Perl::Critic want both package and use-strict to be first
use strict;
use warnings;
## use critic (Modules::RequireExplicitPackage)

package PrefVote::Core::Output;

use utf8;
use charnames qw(:loose);
use feature   qw(say fc);
use autodie;
use parent qw(PrefVote);
use Carp   qw(croak confess);
use Config;
use English;
use Getopt::Long;
use Data::Dumper;
use Readonly;
use YAML::XS qw(Load);
use IPC::Run qw(run);
use PrefVote::Core;
use PrefVote::Core::Exception;
use PrefVote::Core::Float qw(float_external);

# constants for output
Readonly::Hash my %symbols => (
    "win"     => "\N{WHITE HEAVY CHECK MARK}",
    "lose"    => "\N{CROSS MARK}",
    "tie"     => "\N{LARGE BLUE CIRCLE}",
    "lock"    => "\N{LOCK}",
    "n/a"     => "\N{CIRCLED DIVISION SLASH}",
    "unknown" => "\N{WHITE QUESTION MARK ORNAMENT}",
);
my ( %symbol_alias, %output_ctl );

# allow a string as mock stdin for testing
my $testing_mock_stdin;

sub set_mock_stdin
{
    $testing_mock_stdin = shift;
    return;
}

# accessors for output data
sub get_output_dir() {
    if ( not exists $output_ctl{dir}) {
        if ( __PACKAGE__->config_exists("output_dir")) {
            $output_ctl{dir} = __PACKAGE__->config("output_dir");
        } else {
            $output_ctl{dir} = ".";
        }
    }
    return $output_ctl{dir};
}
sub get_output_file() {
    if ( not exists $output_ctl{file}) {
        if ( __PACKAGE__->config_exists("output_file")) {
            $output_ctl{file} = __PACKAGE__->config("output_file");
        } else {
            return;
        }
    }
    return $output_ctl{file};
}
sub get_output_fp() {
    return $output_ctl{fp} // *STDOUT;
}

# initialize output if specified: save dir/file/path and open file
sub _init_output
{
    # get level parameter: 0 = outer level (output to file), 1 = inner level (STDOUT captured for outer, file not used)
    my $level = shift // 0;

    # set parameters from class configuration
    if ( not exists $output_ctl{dir}) {
        if ( __PACKAGE__->config_exists("output_dir")) {
            my $dir = __PACKAGE__->config("output_dir");

            # verify directory
            if ( not -e $dir) {
                PrefVote::Core::Exception->throw( description => "output directory $dir does not exist" );
            }
            if ( not -d $dir) {
                PrefVote::Core::Exception->throw( description => "output directory $dir is not a directory" );
            }
            $output_ctl{dir} = $dir;
        } else {
            $output_ctl{dir} = ".";
        }
    }
    if ( $level == 0 ) {
        # outer level: set file and fp
        if ( __PACKAGE__->config_exists("output_file")) {
            my $file = __PACKAGE__->config("output_file");

            # verify path
            my $path = $output_ctl{dir} . "/" . $file;
            if ( not -e $path) {
                PrefVote::Core::Exception->throw( description => "output file $path does not exist" );
            }
            if ( not -f $path) {
                PrefVote::Core::Exception->throw( description => "output file $path is not a directory" );
            }
            $output_ctl{file} = $file;
            $output_ctl{path} = $path;

            # open file, save descriptor and anon sub to close it
            ## no critic (InputOutput::RequireBriefOpen)  # suppress brief-open warning: a callback will close it
            open( my $fp, ">", $path )
                or PrefVote::Core::Exception->throw( description => "failed to open $path for writing: $!" );
            $output_ctl{fp} = $fp;
            $output_ctl{close} = sub { close $output_ctl{fp}; };
        } else {
            $output_ctl{fp} = *STDOUT;
        }
    } else {
        $output_ctl{fp} = *STDOUT;
    }
    return;
}

# close output if necessary
sub _close_output
{
    if ( exists $output_ctl{close}) {
        $output_ctl{close}()
            or PrefVote::Core::Exception->throw( description => "failed to close $output_ctl{path} after writing: $!" );
    }
    return;
}

# launch external piped-input formatter script using this class as the mainline
sub do_output
{
    my ( $format, $voting_method, $yaml_ref ) = @_;
    $voting_method =~ s/^.*:://x;    # voting method suffix only - this allows optionally providing whole class name

    # pipe the YAML to a subprocess running main() from this class
    _init_output(0);
    my @output_cmd = (
        $Config{perlpath}, "-M" . __PACKAGE__,
        "-e",              __PACKAGE__ . "::main",
        "--",              "--format=$format", "--method=$voting_method", ( __PACKAGE__->debug() ? "--debug" : () )
    );
    run \@output_cmd, sub {
        if ( my $line = shift @$yaml_ref ) { return $line }
    }, $output_ctl{fp};
    _close_output();
    return;
}

# access common Unicode symbols
sub symbol
{
    my $name = shift;
    return $symbols{$name} if ( exists $symbols{$name} );
    if ( exists $symbol_alias{$name} and exists $symbols{ $symbol_alias{$name} } ) {
        return $symbols{ $symbol_alias{$name} };
    }
    return $symbols{unknown};
}

# set aliases for use in symbol lookup
sub set_symbol_alias
{
    my ( $alias, $name ) = @_;
    $symbol_alias{$alias} = $name;
    return;
}

# slurp standard input to a scalar
# returns ref to scalar with file contents to avoid copying large memory block
sub stdinslurp
{
    my $str;
    if ( defined $testing_mock_stdin ) {
        $str = $testing_mock_stdin;
        undef $testing_mock_stdin;
    } else {
        local $/ = undef;
        ## no critic (InputOutput::ProhibitExplicitStdin)
        $str = <STDIN>;
    }
    return \$str;
}

# get list of candidates
sub candidates_list
{
    my ( $class, $result_data ) = @_;

    # get list of candidates ordered by choice_to_result list
    # list is sorted by 1: result place (ascending), 2: candidate key string (alphabetical)
    # the second sort factor keeps results in order for testing
    my $c2r = $result_data->{choice_to_result};
    my @candidates =
        sort { ( $c2r->{$a}[0] == $c2r->{$b}[0] ) ? ( $a cmp $b ) : ( $c2r->{$a}[0] <=> $c2r->{$b}[0] ) } keys %$c2r;
    return @candidates;
}

# output formatting class method (called by PrefVote::Core::format_output())
# requires $format_class (::Text, ::Markdown, ::HTML, etc) implement functions: do_header, do_toc, do_table, do_footer
sub output
{
    my ( $class, $format_class, $method_class, $result_data ) = @_;

    # save output directory parameter (if specified) so auxiliary formatter classes can access it
    _init_output(1);

    # run auxiliary formatter classes if any were specified
    if ( __PACKAGE__->config_exists( "format_aux" )) {
        my $aux_formats = __PACKAGE__->config( "format_aux" );
        my %aux_products;
        foreach my $aux_class ( @$aux_formats ) {
            $aux_products{$aux_class} = $aux_class->do_aux( $result_data );
        }
        __PACKAGE__->config( "aux_products", \%aux_products );
    }

    # generate candidate names list
    my @candidates = $class->candidates_list($result_data);

    # set up for table generation
    binmode( STDOUT, ':encoding(UTF-8)' );

    # print heading
    $format_class->do_header($result_data);

    # generate candidate table of contents
    # if the method output class implements add_result_cols() method, use it to add extra custom columns (for KR2)
    my @toc_rows;
    my $c2r = $result_data->{choice_to_result};
    my @extra_result_headings = ( $method_class->can( "add_result_cols" )
        ? ( $method_class->add_result_cols($result_data))
        : ());
    push @toc_rows, [ "Abbreviation", "Name/description", "Place", "Result", @extra_result_headings ];
    foreach my $name (@candidates) {
        my @extra_result_cols = ( $method_class->can( "add_result_cols" )
            ? ( $method_class->add_result_cols( $result_data, $name ))
            : ());
        push @toc_rows, [ $name, $result_data->{choices}{$name},
            (( $c2r->{$name}[1] // "" ) eq "bound" ? ( "-", "-" ) : @{ $c2r->{$name} } ), @extra_result_cols ];
    }
    $format_class->do_toc( $result_data, \@toc_rows );

    # generate output table
    $method_class->do_counting_table( $format_class, $result_data );

    # display average choice rank table for non-Core voting methods
    if ( $method_class ne __PACKAGE__ ) {
        __PACKAGE__->do_counting_table( $format_class, $result_data, 1 );
    }

    # generate footer (if needed)
    $format_class->do_footer($result_data);

    return 1;
}

# generate counting results table
# VOTING METHODS MUST OVERRIDE THIS TO PROCESS THEIR RESULT
# in PrefVote::Core::Output this is only for testing
# for testing PrefVote::Core::count() uses simplistic ballot-place average, which does not consider total votes
# DO NOT USE PrefVote::Core FOR ACTUAL VOTE COUNTING - USE A SUBCLASS WHICH IMPLEMENTS A PROPER VOTING METHOD
sub do_counting_table
{
    my ( $class, $format_class, $result_data, $is_secondary ) = @_;

    # generate candidate names list
    my @candidates = __PACKAGE__->candidates_list($result_data);
    my $num_cands  = scalar @candidates;
    my $acr        = $result_data->{average_choice_rank};

    # generate output table
    my @result_rows;
    push @result_rows, [ 'Candidate', 'average ranking' ];
    foreach my $cand ( sort { ( $acr->{$a} // $num_cands ) <=> ( $acr->{$b} // $num_cands ) } @candidates ) {
        push @result_rows, [ $cand, float_external( $acr->{$cand} // $num_cands ) ];
    }
    $format_class->do_table( $result_data, \@result_rows, "Average ballot ranking positions",
        "Lower numbers are favored. First place = 1."
            . ( ( $is_secondary // 0 ) ? " Average rank is used to break ties in the primary voting method." : "" ) );

    return;
}

# find an available class for formatting or voting method
# this allows formatting or voting-method string parameters to be case-insensitive match to formatting class suffix
sub class_search
{
    my ( $search, $type ) = @_;

    # try the raw search string as a class first
    my $class_name = $search;
    ## no critic (BuiltinFunctions::ProhibitStringyEval)
    if ( eval "require $class_name" ) {
        __PACKAGE__->debug_print("class_search: $type = $class_name");
        return $search;    # success
    }
    ## critic (BuiltinFunctions::ProhibitStringyEval)

    # search INC path for class if the string wasn't an exact match
    my @search_components = split( '::', $search );
    my $search_filename   = ( pop @search_components ) . ".pm";
    my $search_subpath    = join( '/', @search_components );
    __PACKAGE__->debug_print("search_filename=$search_filename search_subpath=$search_subpath");
    foreach my $inc_dir (@INC) {
        -d $inc_dir or next;
        my $inc_search_path = "$inc_dir/$search_subpath";
        -d $inc_search_path                        or next;
        opendir( my $dirhandle, $inc_search_path ) or next;
        my @all_files = readdir($dirhandle);
        __PACKAGE__->debug_print( "class_search: grepping files " . join( " ", @all_files ) );
        my @files = sort grep { ( fc($_) eq fc($search_filename) ) and -f "$inc_search_path/$_" } @all_files;
        foreach my $file (@files) {
            my $basename = ( substr( $file, -3 ) eq ".pm" ) ? substr( $file, 0, -3 ) : $file;
            $class_name = join( "::", @search_components, $basename );
            __PACKAGE__->debug_print("class_search: candidate $file -> $class_name");
            ## no critic (BuiltinFunctions::ProhibitStringyEval)
            if ( eval "require $class_name" ) {
                __PACKAGE__->debug_print("class_search: $type = $class_name");
                return $class_name;    # success
            }
            ## critic (BuiltinFunctions::ProhibitStringyEval)
        }
    }

    # couldn't find it - throw exception
    PrefVote::Core::Exception->throw( description => "could not load $type class $search" );
}

# search for possibly multiple comma-delimited formatter classes
# The first (and possibly only) result is the primary formatter class. Others are auxiliary (i.e. diagrams).
sub format_search
{
    my $search = shift;
    my @result;

    # split the comma-delimited search parameter and perform searches for each formatter class
    # any failed searches end the program
    foreach my $fmt_class ( split /,/x, $search ) {
        push @result, class_search( __PACKAGE__."::$fmt_class", "formatting" );
    }
    return @result;
}

# mainline to launch appropriate formatter subclass and forward YAML data to it
sub main
{
    my ( $debug, $format, $method );
    __PACKAGE__->debug_print("main()");

    # exception-catching wrapper
    my ( $exitcode, $evalcode );
    $evalcode = eval {

        # process command line
        GetOptions( "debug" => \$debug, "format=s" => \$format, "method=s" => \$method );
        if ( not defined $format or not defined $method ) {
            croak "usage: $0 --format=output_format[,aux_format...] --method=voting_method";
        }
        if ($debug) {
            $Data::Dumper::Sortkeys = 1;
            $Data::Dumper::Indent   = 1;
            __PACKAGE__->debug(1);
        }

        # Check if a class which can handle the requested format exists.
        # If more than one format is specified (comma-delimited), the first is primary - others are also loaded.
        my ( $format_class, @format_aux ) = format_search( $format );
        if ( scalar @format_aux > 0 ) {
            __PACKAGE__->config( "format_aux", \@format_aux );
        }

        # Check if a class which can handle the requested voting method exists.
        # There can only be one voting method specified.
        my $voting_method = PrefVote::Core::supported_method($method);
        if ( not defined $voting_method ) {
            croak "$method is not a supported voting method";
        }
        my $method_class = class_search( "PrefVote::" . $voting_method . "::Output", "voting method" );

        # slurp standard input
        my $yaml_textref = stdinslurp();

        # decode results and configuration data from YAML
        #__PACKAGE__->debug_print("output() receieved YAML: ".Dumper($yaml_textref));
        my @yaml_docs = Load($$yaml_textref);
        __PACKAGE__->debug_print( "output() decoded YAML: " . Dumper( \@yaml_docs ) );
        my $result_data_root = $yaml_docs[0];
        $result_data_root->{voting_method} = $voting_method;  # stash voting method name for templates + diagrams
        my $import_config = $yaml_docs[1];

        # unpack configuration
        foreach my $key ( sort keys %$import_config ) {
            __PACKAGE__->config($key, $import_config->{$key});
        }

        # double check proper formatting and voting method from received data
        # top level hash should be named for votring method
        if ( not exists $result_data_root->{$voting_method} ) {
            croak "voting method $voting_method data not found in input";
        }
        if ( ref $result_data_root->{$voting_method} ne "HASH" ) {
            croak "voting method $voting_method data not formatted correctly";
        }

        # format the output
        # invert boolean success code into program exit code
        $exitcode =
            __PACKAGE__->output( $format_class, $method_class, $result_data_root->{$voting_method} )
            ? 0
            : 1;
        return 1;    # eval completed
    };

    # process exceptions
    if ( not $evalcode ) {
        my $e = $EVAL_ERROR;
        if ( ref $e and $e->isa("PrefVote::Exception") ) {
            say "exception: " . $e->{description};

            #say $e->stack_trace();
            say Dumper($e);
        } else {
            confess $e;
        }
        return 1;
    }
    return $exitcode;
}

1;

__END__

# POD documentation
=encoding utf8

=head1 SYNOPSIS

As called from PrefVote::Core:

    require PrefVote::Core::Output;
    PrefVote::Core::Output::do_output($format, ref $self, [YAML::XS::Dump($self->result_yaml())]);

=head1 DESCRIPTION

⛔ This is for PrefVote internal use only.

PrefVote::Core::Output is called by PrefVote::Core to format results from a vote after counting.
It should not be called directly from user code.

This is the place that calls the output() method of any voting method classes derived from PrefVote::Core.
PrefVote::Core::Output launches a subprocess with itself as the program mainline, receiving the YAML results
via its standard input pipe and calling the subclass' output() method to format it.

=head1 EXAMPLE

An example from running PrefVote test suite data through PrefVote::STV and text output follows:

=over

 Results: Test Vote 006
 2 seats available | 100 ballots
 ┌───────────────┬───────────────────────────┬────────────┐
 │ Abbreviation  │ Name/description          │ Result     │
 ├───────────────┼───────────────────────────┼────────────┤
 │ BORING        │ boring as anything        │ 1/selected │
 │ DYSFUNCTIONAL │ dysfunctional incompetent │ 2/selected │
 │ FACTIOUS      │ factious/divisive         │ 3/placed   │
 │ EVIL          │ evil villain              │ 4/placed   │
 │ ABNORMAL      │ abnormal and antisocial   │ 5/placed   │
 │ CHAOTIC       │ chaotic unpredictable     │ 6/placed   │
 └───────────────┴───────────────────────────┴────────────┘
 Average ballot ranking positions
 ┌───────────────┬─────────────────┐
 │ Candidate     │ average ranking │
 ├───────────────┼─────────────────┤
 │ BORING        │ 2.86301         │
 │ DYSFUNCTIONAL │ 2.88            │
 │ FACTIOUS      │ 2.95946         │
 │ EVIL          │ 2.98611         │
 │ ABNORMAL      │ 3.16667         │
 │ CHAOTIC       │ 3.32857         │
 └───────────────┴─────────────────┘

=back

=head1 SEE ALSO

L<PrefVote::Core>

L<https://github.com/ikluft/prefvote>

=head1 BUGS AND LIMITATIONS

Please report bugs via GitHub at L<https://github.com/ikluft/prefvote/issues>

Patches and enhancements may be submitted via a pull request at L<https://github.com/ikluft/prefvote/pulls>

=cut

