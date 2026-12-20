Kluft Rank-Rate (KR2) voting method documentation
=================================================

⬆ [back to top level of KR2 documentation](./)

* <a href="#algorithm">Algorithm</a>
* <a href="#condorcet-compliance">Condorcet compliance</a>
* <a href="#condorcet-tiebreaking">Condorcet tie-breaking</a>
* <a href="#rating-levels">Rating levels</a>
  * <a href="#comparison-markers">Comparisons involving rating bound markers</a>
* <a href="#planned-changes-2026-12">Planned changes in December 2026</a>

## Details of the Kluft Rank-Rate (KR2) method

With the Schulze and Tideman algorithms named for their authors, I call this the Kluft Rank-Rate (KR2) method.

Technical documentation is in the [PrefVote::KR2 module source code directory](../../lab/perl/kr2/).

A paper on the algorithm will be written in this directory.

### <a name="algorithm">Algorithm</a>

The Kluft Rank-Rate (KR2) voting method combines ranked choice ballots in multiple rating groups to incorporate approval or opposition information into a ranked choice poll or election. KR2 polls/elections can have single or multiple winners, depending on the number of seats (winners per election) configured for the poll.

### <a name="condorcet-compliance">Condorcet compliance</a>

KR2 is a Condorcet-compliant system. That means the definition starts with using ranked preference ballot data to perform pairwise comparisons among all candidates. If one candidate beats all the others in pairwise comparisons, then that candidate is called the "Condorcet Winner".

The Condorcert Winner is a high bar. It is possible for close elections to have two or more candidates make a cycle of beating each other which prevents having a Condorcet Winner. That can be treated like a tie. All Condorcet methods differ in how to handle these ties, also known as the Condorcet Paradox.

KR2 orders the candidates by their [Copeland Score](https://electowiki.org/wiki/Copeland%27s_method), which is the number of pairwise wins minus the pairwise losses, with pairwise ties counting as zero. It acts like a round-robin tournament, where competing teams play against each other to make such a ranking order. Except the ranked preference ballots contain enough information to order the candidates by [Copeland Score](https://electowiki.org/wiki/Copeland%27s_method). A Condorcet Winner, if present, will always win this ranking.

### <a name="condorcet-tiebreaking">Condorcet tie-breaking</a>

A Condorcet paradox, when there is no Condorcet Winner, is treated as a tie and broken by using the average choice rank (ACR), the positions of each choice on each ballot, where 1st choice equals 1, 2nd choice is 2, etc. ACR is used as a secondary sorting criteria so that it won't break Condorcet ordering. ACR is a [positional](https://electowiki.org/wiki/Weighted_positional_method) and [cardinal (numeric)](https://electowiki.org/wiki/Cardinal_voting_systems) method, mathematically equivalent to a Borda Count except reversed to favor lower numbers (sorting in ascending order) instead of higher because of the simplicity value of first place being 1. Thus far, the algorithm is like Black's Method, except that positional data (ACR in this case) is used to break Condorcet paradox ties. And instead of throwing out the Condorcet ordering, ACR is used as a secondary sorting criteria.

### <a name="rating-levels">Rating levels</a>

KR2 ballots can defined before the poll to use multiple rating groups. If no groups are configured, then the vote is a Condorcet-compliant ranked choice algorithm. Testing has so far shown it to be comparable to the Schulze 2004 or Tideman 1987 (Ranked Pairs) methods.

If multiple rating groups are defined, then "rating bound markers" between the groups are inserted in each ballot by the vote entry system at the boundaries as specified by the voter, such as between approve and neutral. By definition of the algorithm, these markers must all be present in the correct order. A ballot missing any rating bound markers or using them out of order must be rejected. For that reason, the rating bound markers must be added by the ballot-input system, using data where the voter sees the ballot grouped by the rating levels.

The number of rating groups in a KR2 election are called levels. The definition of a poll/election must include a level number if one is desired. Otherwise Level 1 is the default setting.

The default setting at Level 1 is compatible with other ranked choice voting algorithms, taking input ballots with the voter's ranking order and no rating bound markers. At that level, it still differentiates from other ranked choice algorithms by how it breaks a Condorcet tie/paradox using average choice rank (ACR).

#### <a name="comparison-markers">Comparisons involving rating bound markers</a>

Sorting PrefVote's voting results involves [three-way comparisons](https://en.wikipedia.org/wiki/Three-way_comparison) between each of the items. A corner case introduced by KR2's rating bound markers is how to handle comparisons when these markers are one or both of the items being compared in result sorting. This scenario only comes into play in cases when there is a tie by both [Condorcet](https://electowiki.org/wiki/Condorcet_method)/[Copeland Score](https://electowiki.org/wiki/Copeland%27s_method) and the average choice rank (ACR). The following rules were made to handle final result ordering in this scenario:

* As in other three-way comparison functions between parameters p1 and p2, 0 means equal/tie, -1 means p1 &lt; p2, +1 means p1 &gt; p2.
* If p1 and p2 are both regular ballot items: equality is a genuine tie (0).
* If p1 and p2 are both rating bound markers: support2 (strong support) &gt; support &gt; neutral &gt; oppose &gt; oppose2 (strong oppose).
* In a tie between a regular ballot item and an oppose marker: the oppose marker is greater.
  * rationale: tying with an oppose marker indicates the option is generally opposed, and must be below the marker in the results to show as opposed.
* In a tie between a regular ballot item and a neutral marker: a tie is allowed meaning neutral or undecided.
  * rationale: unrated items start out by default being tied to neutral when it exists, in even-numbered levels.
* In a tie between a regular ballot item and a support marker: the support marker is lesser.
  * rationale: tying with a support marker indicates the option is generally supported, and must be above the marker in the results to show as supported.

<table>
<tr>
<th rowspan="2" colspan="2">&nbsp;</th>
<th colspan="6">p2</th>
</tr>
<tr>
<th>item</th>
<th>support2</th>
<th>support</th>
<th>neutral</th>
<th>oppose</th>
<th>oppose2</th>
</tr>
<tr>
<th rowspan="6">p1</th>
<th>item</th>
<td>0</td>
<td>+1</td>
<td>+1</td>
<td>0</td>
<td>-1</td>
<td>-1</td>
</tr>
<tr>
<th>support2</th>
<td>-1</td>
<td>n/a</td>
<td>+1</td>
<td>+1</td>
<td>+1</td>
<td>+1</td>
</tr>
<tr>
<th>support</th>
<td>-1</td>
<td>-1</td>
<td>n/a</td>
<td>+1</td>
<td>+1</td>
<td>+1</td>
</tr>
<tr>
<th>neutral</th>
<td>0</td>
<td>-1</td>
<td>-1</td>
<td>n/a</td>
<td>+1</td>
<td>+1</td>
</tr>
<tr>
<th>oppose</th>
<td>+1</td>
<td>-1</td>
<td>-1</td>
<td>-1</td>
<td>n/a</td>
<td>+1</td>
</tr>
<tr>
<th>oppose2</th>
<td>+1</td>
<td>-1</td>
<td>-1</td>
<td>-1</td>
<td>-1</td>
<td>n/a</td>
</tr>
</table>

### <a name="planned-changes-2026-12">Planned changes in December 2026</a>

Analysis of voting at the Portland Linux Kernel Meetup to select the meeting date has come up with some observations and planned tuning of the algorithm. The Copeland Score has not been reliable enough as a primary sorting key, and will only be used to compute Condorcet groupings in the results. The updated algorithm changes sorting keys based on additional tallying of the ratings on each ballot cast.

* KR2 Tier for primary ordering
  * Condorcet Ranking Set number, to group results by Condorcet results. i.e. Smith Winner Set is set 1, Smith Loser Set is last
    * an integer index of the rating (support, neutral, oppose) level of each choice, and
    * the "net support" (support minus oppose) totals for each choice.
    * (note that in KR2 Level 1 there are no ratings and only uses Condorcet sets. So the rating index is always 1 and net support is always 0.)
* In all KR2 levels (1-5), the average choice rank remains the tie-breaker sorting key.
* An internal final sorting key also remains, which handles rules for comparison of rating boundary markers and regular choices so that the choices and markers are sorted in the correct order if they are otherwise equal.  Rating boundary markers always sort against each other in their defined order, support &gt; neutral &gt; oppose.  Regular choices are a tie if they are equal.  A support marker sorts after regular choices in a tie, necessary for the choices to be considered supported.  A neutral marker and a regular choice are allowed to be tied.  An oppose marker sorts before regular choices in a tie, necessary for the choices to be considered opposed.
