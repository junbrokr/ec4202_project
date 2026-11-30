# EC4202 Term Project Part 1: Gate-Level Adders

@meta Junhyung Park | EC4202 Digital Integrated Circuits | Part 1 report

## 1. Overview

This report covers ten gate-level adders written in Verilog for Part 1: four group adders (carry-skip `skip`, carry-lookahead `cla`, carry-select `csel`, carry-increment `cinc`) and six prefix adders (Kogge-Stone `ks`, Sklansky `sk`, Brent-Kung `bk`, Han-Carlson `hc`, Ladner-Fischer `lf`, Knowles `kn`). The ripple-carry adder `rca` came with the kit, and I use it only as the baseline. Every design passed the testbench at N = 16, 32 and 64, and `ks` also passed at N = 2, 3, 4, 5, 7, 8, 12 and 17 because Part 2 reuses it as the final adder of the multiplier.

All numbers below come from the simulator that ships with the kit. Delay follows the logical effort model d = gh + p. Every cell is unit size, so its input capacitance is 3g and the effort delay reduces to gh = C_load / 3. In these units an INV input is 3, the b input of an AOI21 is 6, an XOR2 input is 12 and the output pin load is 12. The parasitic delays that show up on the critical paths are 1 for INV, 7/3 for AOI21 and 4 for MAJI, MUX2I and XOR2. Area is the sum of transistor widths. Energy is the sum over all nodes of (transitions / 2)(C_load + C_par), averaged over 2000 random operations.

The rules limited what I could write. Only cells from `lib/cells.v` and the `fa` / `ha` modules in `lib/fa.v` may carry logic, and `assign` may only rename a wire or tie a constant. Each design takes a `parameter N` and builds its structure with `generate` loops. I did not modify anything in `lib/` or `tb/`.

## 2. Implementation

### 2.1 Group adders

The four group adders split the operands into 4-bit groups, so there are K = N/4 groups. They share one ripple bit: the sum is XOR2(p_i, c_i) and the carry out is MAJI followed by INV. Each bit computes p_i = a_i XOR b_i once, and the ripple bit takes that p_i as an input so the XOR is not built twice. The group propagate signal P = p0·p1·p2·p3 is one NOR2 of two NAND2 gates.

In `skip`, each group ripples from its own carry-in, and a MUX2I chooses the group carry-out: the carry-in when P = 1, the ripple output when P = 0. MUX2I inverts, so an INV follows it. This is the structure in the file header and in lecture 13, slides 18 and 19.

`cla` computes the group generate G = g3 + p3(g2 + p2(g1 + p1·g0)) with three AO21 cells (AOI21 plus INV) and then forms the next group carry as c_{k+1} = G + P·c_k with one more AO21. Only that last AO21 sits on the carry chain between groups. The sums still ripple inside each group, starting from c_k.

`csel` ripples group 0 directly from cin. Every other group builds two ripple chains, one with carry-in 0 and one with carry-in 1, and MUX2I plus INV pairs select the four sums and the carry-out once the real group carry arrives. The chain between groups is therefore one mux per group.

`cinc` builds a ripple prefix inside each group under the assumption that the carry-in is 0, which gives G(i:j) and P(i:j) for every bit. Groups after the first then add one gray cell per bit, G(i:0) = G(i:j) + P(i:j)·G(j−1:0). All gray cells in a group work in parallel, but each group needs the corrected carry of the group below it, so the increment still passes through the groups one at a time. Bit 0 folds cin into its generate with a MAJI.

### 2.2 Prefix adders

The six prefix adders share almost all of their code. The bitwise row makes p_i with an XOR2 and g_i with NAND2 plus INV. Bit 0 folds the carry-in in, G0 = maj(a0, b0, cin), so cin needs no separate cell row. A black cell computes G = G_hi + P_hi·G_lo with AOI21 plus INV and P = P_hi·P_lo with NAND2 plus INV. The last row forms s_i = p_i XOR G(i−1:0), with s_0 = p_0 XOR cin, and cout is G(N−1:0).

The only thing that differs between the six adders is which lower bit a node combines with at each level. In five of the adders that choice is a Verilog function `lo(l, i)` that returns the lower operand's index, or −1 when the node just passes its value down. A pass-through is an `assign`, which the rules allow because it only renames a wire. `ks`, written first, has the same rule inline as a test on i ≥ 2^l. With this layout a new topology meant writing one function and setting the number of levels. Table 1 lists the rule for each adder.

@table Table 1. Prefix network rules. L = log2 N. "Combine cells" counts the AOI21 cells in the prefix network.
| adder | levels | lower operand at level l | combine cells |
| ks | L | i − 2^l, for every i ≥ 2^l | N·L − N + 1 |
| sk | L | last bit of the lower half of each 2^(l+1) block | (N/2)·L |
| bk | 2L − 1 | up-sweep tree, then the mirrored down-sweep tree | 2N − 2 − L |
| hc | L + 1 | Kogge-Stone on odd bits; even bits combine with i − 1 at the last level | (N/2)·L |
| lf | L + 1 | Sklansky on odd bits; even bits combine with i − 1 at the last level | (N/4)·log2(N/2) + N − 1 |
| kn | L | Kogge-Stone, except at the last level each pair of bits shares one lower operand | N·L − N + 1 |

![Kogge-Stone prefix network for N = 8. At level l, bit i combines with bit i − 2^l (dark circles); grey dots pass the value through.](fig/ks_tree.png|4.6)

I counted the AOI21 cells in each netlist and compared them with the formulas in Table 1. They match exactly at N = 16, 32 and 64 (Table 6 in Section 7).

## 3. Functional verification

I ran the kit's testbench with its default settings: 6 directed vectors and 2000 random vectors per run. A run counts as passing only when the log prints `functional errors : 0 (PASS)` and shows no ERROR, WARNING or combinational loop. The script `tools/check.sh` runs one design over several widths and checks all three conditions, and `tools/sweep.sh` runs the full set of 11 designs at N = 16, 32 and 64 in parallel. All 33 runs passed. Figure 2 shows the header of each N = 16 log.

![Header of the N = 16 log for each of the 11 designs, rendered from `sim/<design>_16.txt`.](fig/pass_N16.png|6.3)

Two problems came up during development. The first versions of `skip` and `cla` drove the same carry wire from two places, the group mux and the ripple chain, and the simulator reported an undriven input. Giving each group its own local carry vector fixed it. The second problem was the width requirement for `ks`: Part 2 instantiates it with widths that are not powers of two, so I also ran it at N = 2, 3, 4, 5, 7, 8, 12 and 17. All of those passed.

## 4. Results

Tables 2 to 4 list the results for each width. "Static" is the worst path found by the static timing report, and "sim" is the largest delay the testbench observed over its 2006 vectors. The two agree for every design except `skip`, which Section 5 explains.

@csv 16 Table 2. Results at N = 16.
@csv 32 Table 3. Results at N = 32.
@csv 64 Table 4. Results at N = 64.

![Static delay against area, N = 16. The y axis is logarithmic.](../results/delay_area_N16.png|5.2)

![Static delay against area, N = 32.](../results/delay_area_N32.png|5.2)

![Static delay against area, N = 64.](../results/delay_area_N64.png|5.2)

Doubling N doubles the ripple-carry delay (190, 382, 766 τ) because the carry crosses every bit. The group adders grow roughly in proportion to the number of groups, N/4: `cla` goes from 109 to 158.33 to 257 τ. The prefix adders grow with log2 N, and `ks` adds about 19 τ per doubling (63.33, 81.67, 102 τ). At N = 64 the fastest prefix adder is 7.5 times faster than `rca`, while at N = 16 the gap is 3 times.

Area and energy follow each other closely, because both scale with the number of cells and the capacitance they drive. At N = 64 the ordering by area is rca, skip, cinc, bk, cla, lf, csel, sk = hc, ks = kn. Using static delay, the designs that no other design beats on both area and delay are rca, cinc, bk, lf, hc and ks. `cla`, `csel`, `sk` and `kn` each lose to a neighbor on that curve. `skip` falls off the curve only because of its static number; with its observed delay of 298 τ it would sit between rca and cinc. `hc` gives the best balance in this model: it uses 69% of the area of `ks` (9057 against 13056) and is only 8% slower (110 against 102 τ).

Energy per operation ranks almost the same way as area. At N = 64 it runs from 1912.7 for `rca` to 4687.8 for `kn`, so the fastest adders spend about 2.4 times the energy of the ripple-carry adder on each addition. `sk` and `hc` have the same 898 cells and the same area, yet `hc` uses 4% less energy (3232.4 against 3376.7), and it also makes fewer output transitions per operation (419.6 against 438.6). `ks` and `kn` share cell count and area too, and their energies differ by 0.3%. Among the group adders the cell count at N = 64 is 336 for `skip`, 528 for `cla`, 562 for `cinc` and 571 for `csel`, against 256 for `rca`. `csel` pays for its duplicated ripple chains with the largest area of the four (8874) and the highest energy (3318.4), which is more than `hc` spends while `hc` is 2.6 times faster.

## 5. Static timing and simulation disagree for skip

For `skip` the static timing report gives 228, 460 and 924 τ at N = 16, 32 and 64, while the testbench never observed more than 130, 186 and 298 τ. The static number is even worse than `rca` (190 τ at N = 16). The other ten designs agree within 0.01 τ, which is rounding.

The static report picks a path that runs through all four ripple bits of every group and enters each group mux at its ripple input. Each group on that path costs 3 × (5 + 7) for three MAJI and INV stages, 5 + 3 for the fourth stage, and 5 + 9 for the mux and its INV, which adds up to 58 τ. Three full groups plus a last group that ends on the 12-unit output pin give 3 × 58 + 54 = 228 τ, and the same arithmetic gives 7 × 58 + 54 = 460 and 15 × 58 + 54 = 924, matching the report.

That path cannot be exercised. For a carry to enter a group at its carry-in and ripple through all four bits, every bit must propagate, so p0 = p1 = p2 = p3 = 1. Then P = 1 and the mux takes the skip input, not the ripple output. When the mux does take the ripple output, P = 0, and some bit in the group generates or kills the carry, so the group's own carry-in never reaches the end of the chain. One case needs care: a carry generated inside a group can still ripple to that group's mux through the `a` input while P = 0. That is how the real worst path begins. What is false is only the segment in which a carry enters at a group's carry-in, crosses all four bits and leaves through the ripple input.

The slowest vector the testbench found is a = ffff, b = 0001, cin = 0 at N = 16. Bit 0 generates a carry, which ripples through the rest of group 0. Group 0 has P = 0, so its mux takes the ripple output, and every later group has P = 1, so the carry skips through their muxes. Inside the last group the carry still has to ripple to produce the sums. This is the path lecture 13 assumes for the carry-skip delay. It also explains how the observed delay grows: from N = 16 to 32 it rises by 56 τ over four extra groups, and from 32 to 64 by 112 τ over eight, which is 14 τ per group. That equals one MUX2I (5 τ) plus its INV driving 24 units (9 τ), the cost of a skipped group.

The 130 τ figure is the largest delay observed over 2006 vectors, and the testbench measures it as one transition between consecutive vectors. It is not a proven bound. The hand count of the path above gives the same 130, 186 and 298 τ, so I am fairly confident it is the worst case, but no exhaustive search was run.

Whether the static number ends up worse than `rca` depends on the structure. The file header asks for a mux that selects between the carry-in and the ripple output, and with that mux the false path is part of the netlist, so a structural timer will always report it. Writing the group carry as G + P·c would remove the false path, but that is a lookahead structure, and it is how `cla` is built here. In a real design flow the false path would be declared as a timing exception and dropped from analysis.

## 6. Critical path and hand calculation

To check the simulator, I recomputed the `ks` critical path at N = 16 by hand. The path starts at a0, goes through the MAJI that folds cin into bit 0, and then through one black cell per level on bits 1, 3, 7 and 15 until it reaches cout.

@table Table 5. Hand calculation of the ks critical path at N = 16, compared with `sim/ks_16.txt`.
| stage | cell | C_load | gh | p | d | report |
| bit 0 fold | MAJI | 3 | 1 | 4 | 5 | 5.00 |
| bit 0 G | INV | 36 | 12 | 1 | 13 | 13.00 |
| level 0, bit 1 | AOI21 + INV | 3, 30 | 1, 10 | 7/3, 1 | 3.33 + 11 | 3.33, 11.00 |
| level 1, bit 3 | AOI21 + INV | 3, 24 | 1, 8 | 7/3, 1 | 3.33 + 9 | 3.33, 9.00 |
| level 2, bit 7 | AOI21 + INV | 3, 18 | 1, 6 | 7/3, 1 | 3.33 + 7 | 3.33, 7.00 |
| level 3, bit 15 | AOI21 + INV | 3, 12 | 1, 4 | 7/3, 1 | 3.33 + 5 | 3.33, 5.00 |
| total | | | | | 63.33 | 63.33 |

Most of the delay sits in the INV stages, and the INV load comes from fanout. The INV that holds G0 drives the XOR2 for s1 (12) and the b inputs of four AOI21 cells, one per level, that use bit 0 as the lower operand (4 × 6 = 24), for 36 in total. Each later node on the path has one fewer AOI21 to drive, so the load falls to 30, 24, 18 and finally 12, the output pin. The total of 63.33 τ matches the report exactly.

The same calculation explains why `sk` is slow at N = 64. Along its critical path the INV load grows by twice as much at each level: 18, 24, 36, 60, 108 and then 204 at level 4, bit 31. That node drives 32 AOI21 b inputs (32 × 6 = 192) plus one XOR2 (12). Its effort delay is 204 / 3 = 68, so the stage takes 69 τ, about a third of the 194 τ path. Sklansky reaches the minimum number of levels, but its fanout of N/2 + 1 costs more than the extra levels of `bk` in a model with no buffers or sizing, so `sk` (194 τ) ends up slower than `bk` (163.33 τ).

## 7. Comparison with lecture 13, slide 37

Slide 37 lists the cell count of the main prefix networks. My exact formulas agree with the slide's approximations, and the measured counts match my formulas at every width.

@table Table 6. Number of combine cells (AOI21) in the prefix network.
| adder | slide 37 | exact formula | N = 16 | N = 32 | N = 64 |
| bk | about 2N | 2N − 2 − log2 N | 26 | 57 | 120 |
| sk | 0.5 N log2 N | (N/2) log2 N | 32 | 80 | 192 |
| ks | about N log2 N | N log2 N − N + 1 | 49 | 129 | 321 |
| hc | not listed | (N/2) log2 N | 32 | 80 | 192 |
| lf | not listed | (N/4) log2(N/2) + N − 1 | 27 | 63 | 143 |
| kn | not listed | same as ks | 49 | 129 | 321 |

@table Table 7. Logic levels, maximum fanout and static delay at N = 64, sorted by delay.
| design | logic levels | max fanout | static delay (τ) |
| ks | log2 N = 6 | 2 | 102 |
| hc | log2 N + 1 = 7 | 2 | 110 |
| kn | log2 N = 6 | 3 | 118 |
| lf | log2 N + 1 = 7 | N/4 + 1 | 152.33 |
| bk | 2 log2 N − 1 = 11 | 2 | 163.33 |
| sk | log2 N = 6 | N/2 + 1 | 194 |
| cla | N/4 group carries in series | | 257 |
| csel | N/4 muxes in series | | 286 |
| cinc | N/4 + 2 | | 294 |
| rca | N − 1 | | 766 |
| skip | N/4 + 5 | | 924 static, 298 observed |

The results agree with the slide's main point: tree adders are faster than group adders, and the gap grows with N. At N = 64 all six prefix adders beat all four group adders. The one ranking the slide does not predict is `sk`. Counting levels alone, Sklansky should be as fast as Kogge-Stone, but in this model fanout enters the delay directly and `sk` drops below `bk`. `kn` is slightly slower than `ks` because its last level gives one node a lateral fanout of 2. In silicon, `kn` would need about half the wiring tracks of `ks`, but the model has no wires, so that advantage does not appear here.

## 8. Limits of the model

Several effects that would change the ranking on a real chip are missing from this model. It has no wire capacitance, so the N/2 long wires in `ks` and the long fanout wires in `sk` cost nothing; this favors `ks` and `kn`. Every gate is unit size and there are no buffers, so a high-fanout node cannot be driven by a larger gate. Sizing the fanout nodes would shorten `sk` and `lf` considerably. The parasitic delay of a cell is the same for every input pin, so input ordering cannot help. The energy figure counts only switching energy, with glitches included through the transition count; short-circuit current and leakage are not modeled. There is no process, voltage or temperature variation. The static timer looks only at structure, so it cannot tell a false path from a real one, and that is why the `skip` numbers in Section 5 disagree.

## 9. Summary

All ten adders pass the default testbench at N = 16, 32 and 64, and `ks` also passes at every other width tried between 2 and 17. At N = 64, `ks` is the fastest at 102 τ and `hc` gives nearly the same delay (110 τ) with 69% of the area. The hand calculation of the `ks` path reproduces the reported 63.33 τ exactly, and the `sk` path shows that in a unit-size model Sklansky is limited by fanout, since it already has the minimum number of levels. The only disagreement between static timing and simulation is `skip`, where the static path is false; the observed worst case of 130 τ at N = 16 matches a hand count of the true path.
