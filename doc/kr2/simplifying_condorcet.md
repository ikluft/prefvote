Kluft Rank-Rate (KR2) voting method documentation
=================================================

⬆️ [back to top level of KR2 documentation](./)

## Simplifying Condorcet for acceptance by the public

In elections, ["Ranked Choice Voting" (RCV)](https://electowiki.org/wiki/Instant-runoff_voting) is becoming more widely accepted as a step up from the old ["First Past the Post" (FPTP)](https://electowiki.org/wiki/First_Past_the_Post_electoral_system) voting. Instead of voting for just one candidate, Ranked Choice allows voters to submit their preferences in order. With more information available about voters' intentions, the system can eliminate run-off elections by handling everything in one pass.

While RCV is a big step up from FPTP, there are limitations to the ["Single Transferable Vote" (STV)](https://electowiki.org/wiki/Single_transferable_vote) method which is usually used to implement what is called Instant Runoff Voting (IRV). The method eliminates a candidate from the bottom of the list if no one wins, or picks from the top of the list if they win. In this multi-winner variant, votes are processed again in multiple rounds, transferring votes to the next choices on voters' ballots as their initial choices get eliminated. While STV is better than FPTP, in close elections STV can have some quirks on which candidates to whom it transfers votes. That effect has been used by opponents (such as proponents of other voting methods) to downplay RCV.

There are better ranked choice algorithms at capturing voters' intent, including properly differentiating similar candidates without splitting the vote between them. Variations of the [Condorcet Method](https://electowiki.org/wiki/Condorcet_method) make pairwise comparisons of candidates' wins against others, and pick one if they are preferred against everyone else. But there isn't always a "Condorcet winner" who beats all other candidates in pairwise comparisons. So all Condorcet-based voting methods add some form of tie-breaking to select a winner. Condorcet methods are accepted by mathematicians and computer scientists as much more effective voting methods than FPTP or STV.

So Condorcet methods are better. But they tend to be too complicated to explain to the non-technical public. While the [Schulze](https://electowiki.org/wiki/Schulze_method) and [Tideman/Ranked Pairs](https://electowiki.org/wiki/Ranked_Pairs) methods are mathematically and technically sound, they involve graph theory algorithms which are much too complex to explain for public acceptance. We must solve that before Condorcet algorithms can break through to become acceptable for wider public use.

Condorcet pairwise comparisons can be explained to the public as a close analogy to a sports round-robin tournament system. But just like round-robin tournaments need tie-breaking, so does Condorcet voting. KR2 orders choices in the results by wins minus losses with ties counting 0 (Copeland Score). The Average Choice Rank (ACR) used by KR2 for tie-breaking is analagous to a star-rating system, except counting in ascending order from 1 for the first choice on a ballot.
