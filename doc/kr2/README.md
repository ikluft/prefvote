Kluft Rank-Rate (KR2) voting method documentation
=================================================

The Kluft Rank-Rate (KR2) voting method is intended to advance preference/ranked choice voting. It can be used even for small groups to combine individual rankings into the group's ranking. It's designed to capture more of voters' intent from a ranked-choice ballot. It begins with a ranked-choice ballot for pairwise comparison of all choices, similar to a round-robin tournament. It breaks ties by using choices' average position on the ballot as a rating. Optionally, a poll can be configured to allow voters to rate choices as support, neutral or oppose categories.

## Contents

### On this page

* <a href="#overview">Overview of the Kluft Rank-Rate (KR2) algorithm</a>
* <a href="#how-kr2-works">How the Kluft Rank-Rate (KR2) algorithm works</a>

### Resources in this directory

* [Simplifying Condorcet for acceptance by the public](simplifying_condorcet.md)
* [Details of the Kluft Rank-Rate (KR2) method](kr2_algorithm.md)

<hr>

## <a name="overview">Overview of the Kluft Rank-Rate (KR2) algorithm</a>

> High level summary: the Kluft Rank-Rate (KR2) algorithm takes individuals' preference-ordered rankings as ballots and combines them to make the community's ranking as a result. Ranked ballots are used in a Condorcet pairwise round-robin comparison. Results are initially split into groups by Condorcet Sets. The ranked ballots are also scanned for the position given to each choice (1st = 1, 2nd = 2, 3rd = 3, etc), averaged for each choice into its Average Choice Rank (ACR), as a positional voting system used for the secondary (tie-breaking) sorting criteria, in ascending order. If the poll is configured to accept rating levels, the support, neutral or oppose markers are shown as separate categories to the voter, then included as rating boundary markers in order between each category's lists as choices in the ballot. Any items which have ties in the primary and secondary sorting criteria are subject to tie-breaking rules to handle special cases if rating boundary markers are involved.

[Condorcet-compliant voting methods](https://electowiki.org/wiki/Condorcet_method) had been theorized for centuries, with increasing attention from actual use in recent decades. All Condorcet-based voting methods make pairwise round-robin comparison of voter preferences between candidates. They have proven to be technically sound. But complexity has been a barrier to public acceptance.

All Condorcet methods have some kind of tie-breaking when no candidates win outright on the Condorcet criteria. The Tideman/Ranked Pairs and Schulze algorithms use graph theory algorithms to break ties. The KR2 algorithm uses rating data and a positional method for tie-breaking. The KR2 algorithm has been tested against random voting data, with satisfactory results. It's being tested in a small group setting for preferences on scheduling a technical meetup. The next step is to write a paper about it.

KR2 is similar to other Condorcet voting systems in making pairwise round-robin comparisons of candidates to choose the Condorcet Winner, if one exists. But it differs in the following ways:

* KR2 always produces a community ranking order from individuals' ranking orders (ballots). It is not just a single-winner system, though may be configured to select only the top choice as the winner.
* In case there is no Condorcet Winner, a choice which beats all others in pairwise round-robin contests, or if there are ties in any positions of the resulting ranking order, ties are broken by the Average Choice Rank (ACR). ACR is also described as average ballot ranking position. This is a rating where lower numbers are better, and 1st place equals 1. This is a [positional](https://electowiki.org/wiki/Weighted_positional_method) and [cardinal (numeric)](https://electowiki.org/wiki/Cardinal_voting_systems) voting system like an inverted-order rating or star voting.
* KR2 polls may be configured per poll, before voting begins, from 1-5 rating levels as described below. Voters rate choices by categories like support, neutral and oppose. Boundaries between rating levels are part of the data in each ballot. The rating boundaries are always in the same order on each ballot. Otherwise the ballot would be rejected. That makes the rating boundaries always the same order in the results as well. Votes will land in the ordering in support, neutral and oppose (or whichever categories were configured) relative to voter preferences. Choices which fall below the oppose boundary are listed as eliminated in the results, even if that leaves vacancies in the number of seats available for election.

KR2 adds an additional feature of rating levels. These are optionally selected by the polltaker/administrator before starting the poll. If enabled, voters rate choices by approval, neutrality or opposition. While the ballot input interface may vary, voters put each choice into one of the support/neutral/oppose rating categories, and rank choices within each category. The KR2 level indicates how many rating groups are used.

* At Level 1, rating is disabled and everything is in one group, like other ranked voting algorithms. (KR2 still differs from other Condorcet methods by using average choice rank for tie-breaking.)
* Level 2 has two rating groups: approve and oppose.
* Level 3 has three rating groups: approve, neutral and oppose. This is expected to be the most common.
* Level 4 has four rating groups: strong approve, approve, oppose and strong oppose.
* Level 5 has five rating groups: strong approve, approve, neutral, oppose and strong oppose.

The ratings are handled by including rating bound markers in the ballot to divide the voter's choices. The bound markers are excluded from lists of winning or losing choices, but can be configured as thresholds of acceptance or rejection. The rating bound markers must be in the correct order, wherever they are among the voter's selections - otherwise the ballot will be rejected. The results will then include rating bound markers among the list of choices. Results which show choices falling below the threshold(s) of opposition are marked as eliminated, even if it leaves one or more available seats of a multi-winner race vacant.

## <a name="how-kr2-works">How the Kluft Rank-Rate (KR2) algorithm works</a>

The KR2 algorithm takes ranked-choice ballots. For polls configured as KR2 Level 1, which has no grouping by rating categories, these are identical to ranked-choice ballots in STV, Schulze and Ranked Pairs.

In KR2 Levels 2-5, KR2 adds rating levels where voters rank choices on each ballot into any of the available rating categories such as support, neutral or oppose. In KR2 Levels 2-5, a unique feature resulting from multiple rating categories on each ballot is that the rating boundaries enter the counting process listed like candidates in their order on each submitted ballot. The rating boundary markers are always in the same order, for example the support marker always ranks higher than the oppose marker. During the vote counting, rating bound markers are counted like any other choices/candidates into the result ranking order.

Ballots in a KR2 poll have choices ranked within separate groupings for each rating (for example, support, neutral and oppose). The groupings of each ballot are combined into one list with "rating boundary markers" inserted between the list. The markers are treated like any other choice/candidate during the ranked choice processing, which take all the individual rankings on ballots to produce a community ranking result. Then the rating boundary markers become dividers between the rating results of the community ranking.

Ballots are each processed in three different ways to compute the result.

* The ranking order of each ballot (including rating boundary markers) goes to the Condorcet round-robin comparisons to make the margin-of-victory matrix. Analysis for Condorcet sets, either a Condorcet Winner who beats all other choices or a group which has wins between each other but beat all other candidates. The Condorcet Sets become the primary sorting key of the results.
* Each choice on the ballot is tallied for its position relative to rating boundary markers, incrementing a count of ratings (i.e. support, neutral, oppose) for that choice. The support tally minus the oppose tally becomes the "net support" metric which is the secondary (tie-breaking) sorting key for the results.
* Each choice on the ballot is tallied for its position (1 for 1st place, 2 for 2nd place, etc) and tallied for an Average Choice Rank (ACR) for each choice. ACR is used as the third (tie-breaking) sorting key in the results.

All choices/candidates are compared to each of the others in pairwise round-robin comparisons to make a Margin of Victory Matrix showing how each choice compares in rankings against all others. Results are initially separated into groups by Condorcet Sets. If a Condorcet Winner exists, who beats all other candidates in pairwise comparisons, they will be a single-member Condorcet Set. If multiple candidates have wins or ties against each other but beat the other candidates, they make a Condorcet Set. Successive rounds of Condorcet Sets are made with remaining candidates.

Any ties in Condorcet Sets are broken by rating tallies using "net support" (total support minus total oppose on ballots).

The Average Choice Rank (ACR) makes the final tie-breaking sorting key for the result ranking order. 

In the results, the rating boundary markers regain special treatment different from candidates.

* Rating boundary markers divide the results back into groupings by the same rating categories that were shown on the ballots.
* The relative preferences of candidates above or below the rating boundary markers become ratings groups in the results.
* In the case of rating boundary markers within a Condorcet Set, the entire set acquires the rating of the marker. For example, the _support marker would turn all the items tied (by Condorcet Set) with it to the support rating level.
* If two or more markers occur in a Condorcet Set, the markers retain their fixed rating but the choices in the group are set to the average of the ratings.

For example, choices/candidates which beat the support marker are considered supported by the voters. Choices which rank lower than the neutral marker in Levels 2 & 4 or the oppose marker in Levels 3 & 5 are considered opposed by the voters. Choices which rank below the neutral or oppose marker are listed as eliminated in the final results, disqualified even if not all available seats were filled.
