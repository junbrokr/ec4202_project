# EC4202 Term Project Part 1: Gate-Level Adder

@meta Junhyung Park | EC4202 디지털집적회로 | Part 1 보고서

## 1. 개요

이 보고서는 Part 1에서 Verilog로 작성한 gate-level adder 10종을 다룬다. group adder는 carry-skip(`skip`), carry-lookahead(`cla`), carry-select(`csel`), carry-increment(`cinc`) 4종이다. prefix adder는 Kogge-Stone(`ks`), Sklansky(`sk`), Brent-Kung(`bk`), Han-Carlson(`hc`), Ladner-Fischer(`lf`), Knowles(`kn`) 6종이다. ripple-carry adder(`rca`)는 kit에 들어 있던 예제이고, 여기서는 비교 기준으로만 쓴다. 모든 설계가 N = 16, 32, 64에서 testbench를 통과했다. `ks`는 Part 2 multiplier의 final adder로 다시 쓰기 때문에 N = 2, 3, 4, 5, 7, 8, 12, 17에서도 확인했고 모두 통과했다.

아래 수치는 모두 kit에 포함된 simulator에서 나왔다. delay는 logical effort 모델 d = gh + p를 따른다. 모든 cell이 unit size이므로 입력 capacitance가 3g이고, effort delay는 gh = C_load / 3이 된다. 이 단위로 INV 입력은 3, AOI21의 b 입력은 6, XOR2 입력은 12, output pin load는 12다. critical path에 나오는 parasitic delay는 INV 1, AOI21 7/3, MAJI·MUX2I·XOR2 4다. area는 transistor width의 합이다. energy는 모든 node에서 (transition 수 / 2)(C_load + C_par)를 더한 값이고, random 연산 2000번의 평균이다.

작성 규칙이 구현 방식을 정했다. logic은 `lib/cells.v`의 cell과 `lib/fa.v`의 `fa` / `ha`로만 만들 수 있고, `assign`은 wire 이름을 바꾸거나 상수를 연결할 때만 쓴다. 각 설계는 `parameter N`을 받고 `generate` loop로 구조를 만든다. `lib/`와 `tb/`는 전혀 수정하지 않았다.

## 2. 구현

### 2.1 Group adder

group adder 4종은 operand를 4-bit group으로 나눈다. group 수는 K = N/4다. 네 설계는 같은 ripple bit를 쓴다. sum은 XOR2(p_i, c_i)이고, carry-out은 MAJI 뒤에 INV를 붙여 만든다. p_i = a_i XOR b_i는 bit마다 한 번만 계산하고 ripple bit에 입력으로 넘긴다. 이렇게 하면 XOR를 두 번 만들지 않는다. group propagate P = p0·p1·p2·p3는 NAND2 두 개를 NOR2 하나로 묶어 만든다.

`skip`은 group마다 자기 carry-in에서 ripple을 시작한다. group carry-out은 MUX2I가 고른다. P = 1이면 carry-in을, P = 0이면 ripple 출력을 고른다. MUX2I는 출력을 반전하므로 뒤에 INV를 붙였다. 이 구조는 파일 header와 lecture 13 slide 18, 19에 나온 그대로다.

`cla`는 AO21(AOI21 + INV) 세 개로 group generate G = g3 + p3(g2 + p2(g1 + p1·g0))를 만든다. 그다음 AO21 하나로 다음 group carry c_{k+1} = G + P·c_k를 만든다. group 사이 carry chain에 들어가는 cell은 이 마지막 AO21 하나뿐이다. sum은 여전히 group 안에서 c_k부터 ripple로 계산한다.

`csel`은 group 0을 cin에서 바로 ripple한다. 나머지 group은 carry-in이 0인 ripple과 1인 ripple을 둘 다 만든다. 실제 group carry가 도착하면 MUX2I와 INV 쌍이 sum 4개와 carry-out을 고른다. 그래서 group 사이 chain은 group당 mux 하나다.

`cinc`는 carry-in이 0이라고 가정하고 group 안에서 ripple prefix를 만든다. 그러면 bit마다 G(i:j)와 P(i:j)가 나온다. 두 번째 group부터는 bit마다 gray cell 하나를 더해 G(i:0) = G(i:j) + P(i:j)·G(j−1:0)을 구한다. 한 group 안의 gray cell은 동시에 동작한다. 하지만 각 group은 아래 group의 보정된 carry가 있어야 하므로, increment는 결국 group을 하나씩 거쳐 올라간다. bit 0은 MAJI로 cin을 generate에 접어 넣는다.

### 2.2 Prefix adder

prefix adder 6종은 코드 대부분을 공유한다. bitwise 행은 XOR2로 p_i를, NAND2 + INV로 g_i를 만든다. bit 0은 carry-in을 G0 = maj(a0, b0, cin)으로 접어 넣는다. 그래서 cin을 위한 행을 따로 두지 않는다. black cell은 AOI21 + INV로 G = G_hi + P_hi·G_lo를, NAND2 + INV로 P = P_hi·P_lo를 만든다. 마지막 행은 s_i = p_i XOR G(i−1:0)을 계산하고, s_0 = p_0 XOR cin이다. cout은 G(N−1:0)이다.

여섯 adder의 차이는 level마다 각 node가 어느 아래 bit와 결합하는지뿐이다. 다섯 adder는 이 규칙을 Verilog function `lo(l, i)`로 썼다. 이 함수는 아래 operand의 index를 돌려주고, node가 값을 그대로 내려보내기만 할 때는 −1을 돌려준다. 그대로 내려보내는 경우는 `assign`으로 처리했다. wire 이름만 바꾸는 것이라 규칙에 맞다. 가장 먼저 만든 `ks`는 같은 규칙을 i ≥ 2^l 조건으로 직접 썼다. 이 방식에서는 새 topology를 만들 때 function 하나를 쓰고 level 수만 정하면 된다. 표 1에 adder별 규칙을 정리했다.

@table 표 1. Prefix network 규칙. L = log2 N. "결합 cell"은 prefix network의 AOI21 수다.
| adder | level 수 | level l에서 아래 operand | 결합 cell |
| ks | L | i ≥ 2^l인 모든 i에서 i − 2^l | N·L − N + 1 |
| sk | L | 2^(l+1) block마다 아래 절반의 마지막 bit | (N/2)·L |
| bk | 2L − 1 | 올라가는 tree 뒤에 대칭인 내려가는 tree | 2N − 2 − L |
| hc | L + 1 | 홀수 bit에 Kogge-Stone, 짝수 bit는 마지막 level에서 i − 1과 결합 | (N/2)·L |
| lf | L + 1 | 홀수 bit에 Sklansky, 짝수 bit는 마지막 level에서 i − 1과 결합 | (N/4)·log2(N/2) + N − 1 |
| kn | L | Kogge-Stone과 같고, 마지막 level에서만 두 bit가 아래 operand 하나를 공유 | N·L − N + 1 |

![N = 8 Kogge-Stone prefix network. level l에서 bit i는 bit i − 2^l과 결합한다(진한 원). 회색 점은 값을 그대로 내려보낸다.](fig/ks_tree.png|4.6)

각 netlist의 AOI21 수를 세어 표 1의 식과 비교했다. N = 16, 32, 64 모두 정확히 일치했다(7절 표 6).

## 3. 기능 검증

kit의 testbench를 기본 설정으로 돌렸다. run마다 directed vector 6개와 random vector 2000개를 넣는다. log에 `functional errors : 0 (PASS)`가 찍히고 ERROR, WARNING, combinational loop가 없어야 통과로 본다. `tools/check.sh`는 한 설계를 여러 폭으로 돌리고 세 조건을 모두 검사한다. `tools/sweep.sh`는 11개 설계를 N = 16, 32, 64로 병렬 실행한다. 33번 모두 통과했다. 그림 2는 N = 16 log의 앞부분이다.

![11개 설계의 N = 16 log 앞부분. `sim/<design>_16.txt`에서 그대로 가져왔다.](fig/pass_N16.png|6.3)

개발 중 문제가 두 번 생겼다. 처음 작성한 `skip`과 `cla`는 같은 carry wire를 group mux와 ripple chain 두 곳에서 구동했고, simulator가 구동되지 않는 입력이 있다고 보고했다. group마다 local carry vector를 따로 두어 해결했다. 두 번째는 `ks`의 폭 조건이다. Part 2는 2의 거듭제곱이 아닌 폭으로 `ks`를 쓰므로 N = 2, 3, 4, 5, 7, 8, 12, 17에서도 돌렸다. 모두 통과했다.

## 4. 결과

표 2~4는 폭별 결과다. "static"은 static timing report가 찾은 최장 경로이고, "sim"은 testbench가 vector 2006개에서 관측한 가장 큰 delay다. `skip`을 빼면 두 값이 모두 같다. `skip`은 5절에서 따로 설명한다.

@csv 16 표 2. N = 16 결과.
@csv 32 표 3. N = 32 결과.
@csv 64 표 4. N = 64 결과.

![N = 16에서 static delay와 area. y축은 log scale이다.](../results/delay_area_N16.png|5.2)

![N = 32에서 static delay와 area.](../results/delay_area_N32.png|5.2)

![N = 64에서 static delay와 area.](../results/delay_area_N64.png|5.2)

ripple-carry delay는 N이 두 배가 될 때마다 두 배가 된다(190, 382, 766 τ). carry가 모든 bit를 지나가기 때문이다. group adder는 group 수 N/4에 거의 비례해 늘어난다. `cla`는 109, 158.33, 257 τ다. prefix adder는 log2 N에 따라 늘어나고, `ks`는 폭이 두 배가 될 때마다 약 19 τ씩 늘어난다(63.33, 81.67, 102 τ). N = 64에서 가장 빠른 prefix adder는 `rca`보다 7.5배 빠르다. N = 16에서는 3배였다.

area와 energy는 거의 같이 움직인다. 둘 다 cell 수와 cell이 구동하는 capacitance에 비례하기 때문이다. N = 64에서 area 순서는 rca, skip, cinc, bk, cla, lf, csel, sk = hc, ks = kn이다. static delay로 보면 area와 delay 둘 다에서 다른 설계에 지지 않는 설계는 rca, cinc, bk, lf, hc, ks다. `cla`, `csel`, `sk`, `kn`은 이 곡선 위의 이웃 설계에 밀린다. `skip`이 곡선 밖에 있는 이유는 static 값 하나 때문이다. 관측값 298 τ를 쓰면 rca와 cinc 사이에 들어간다. 이 모델에서 가장 균형이 좋은 설계는 `hc`다. `ks` area의 69%(9057 대 13056)만 쓰면서 delay는 8%만 느리다(110 대 102 τ).

연산당 energy 순서도 area 순서와 거의 같다. N = 64에서 `rca`의 1912.7부터 `kn`의 4687.8까지 분포하므로, 가장 빠른 adder는 덧셈 한 번에 ripple-carry adder의 약 2.4배 energy를 쓴다. `sk`와 `hc`는 cell 898개와 area가 같지만 `hc`의 energy가 4% 적다(3232.4 대 3376.7). 연산당 output transition도 `hc`가 적다(419.6 대 438.6). `ks`와 `kn`도 cell 수와 area가 같고, energy 차이는 0.3%다. N = 64에서 group adder의 cell 수는 `skip` 336, `cla` 528, `cinc` 562, `csel` 571이고, `rca`는 256이다. `csel`은 ripple chain을 두 벌 만드는 대가로 네 group adder 중 area(8874)와 energy(3318.4)가 가장 크다. 이 energy는 2.6배 빠른 `hc`보다도 크다.

## 5. skip에서 static timing과 simulation이 다른 이유

`skip`의 static timing은 N = 16, 32, 64에서 228, 460, 924 τ다. testbench가 관측한 최댓값은 130, 186, 298 τ를 넘지 않았다. static 값은 `rca`(N = 16에서 190 τ)보다도 나쁘다. 나머지 10개 설계는 두 값 차이가 0.01 τ 이하이고, 이는 반올림 차이다.

static report는 모든 group에서 ripple bit 네 개를 다 지나 group mux의 ripple 입력으로 들어가는 경로를 골랐다. 이 경로에서 group 하나의 비용은 MAJI와 INV 세 단에 3 × (5 + 7), 네 번째 단에 5 + 3, mux와 INV에 5 + 9로 합이 58 τ다. 완전한 group 세 개와 12-unit output pin에서 끝나는 마지막 group을 더하면 3 × 58 + 54 = 228 τ다. 같은 계산으로 7 × 58 + 54 = 460, 15 × 58 + 54 = 924가 나오고 report와 일치한다.

이 경로는 실제로 활성화되지 않는다. carry가 group의 carry-in으로 들어와 네 bit를 모두 ripple로 지나려면 모든 bit가 propagate해야 하므로 p0 = p1 = p2 = p3 = 1이다. 그러면 P = 1이 되고 mux는 ripple 출력이 아니라 skip 입력을 고른다. 반대로 mux가 ripple 출력을 고르는 경우는 P = 0이다. 이때는 group 안의 어떤 bit가 carry를 generate하거나 kill하므로, group의 carry-in은 chain 끝까지 가지 못한다. 한 가지 경우는 구분해야 한다. group 안에서 generate된 carry는 P = 0인 상태에서 `a` 입력을 거쳐 그 group의 mux까지 갈 수 있다. 실제 최악 경로가 바로 이렇게 시작한다. false인 것은 carry가 group의 carry-in으로 들어와 네 bit를 다 지나고 ripple 입력으로 나가는 구간뿐이다.

testbench가 찾은 가장 느린 vector는 N = 16에서 a = ffff, b = 0001, cin = 0이다. bit 0이 carry를 generate하고, 이 carry가 group 0의 나머지 bit를 ripple로 지난다. group 0은 P = 0이라 mux가 ripple 출력을 고른다. 그 뒤 group은 모두 P = 1이라 carry가 mux로 건너뛴다. 마지막 group 안에서는 sum을 만들려고 carry가 다시 ripple한다. lecture 13이 carry-skip delay를 계산할 때 가정하는 경로와 같다. 이 경로로 관측값의 증가도 설명된다. N = 16에서 32로 가면 group이 4개 늘고 delay는 56 τ 늘어난다. 32에서 64로 가면 group 8개에 112 τ가 는다. 둘 다 group당 14 τ다. MUX2I 하나(5 τ)와 24-unit을 구동하는 INV(9 τ)를 더한 값이고, group 하나를 건너뛰는 비용과 같다.

130 τ는 vector 2006개에서 관측한 최댓값이다. testbench는 이 값을 연속한 두 vector 사이의 transition 하나로 측정한다. 증명된 상한은 아니다. 위 경로를 손으로 계산하면 130, 186, 298 τ가 똑같이 나오므로 최악 경로라고 볼 근거는 있다. 다만 모든 입력을 검사하지는 않았다.

static 값이 `rca`보다 나빠지는지는 구조에 달려 있다. 파일 header는 carry-in과 ripple 출력 중 하나를 고르는 mux를 쓰라고 한다. 이 mux가 있는 한 false path가 netlist에 남으므로, 구조만 보는 timer는 항상 이 경로를 보고한다. group carry를 G + P·c로 쓰면 false path가 사라진다. 하지만 그건 lookahead 구조이고, 이 프로젝트의 `cla`가 바로 그렇게 만들어져 있다. 실제 설계 flow에서는 이 경로를 timing exception으로 지정해 분석에서 뺀다.

## 6. Critical path와 손계산

simulator를 확인하려고 N = 16 `ks`의 critical path를 손으로 다시 계산했다. 경로는 a0에서 시작해 bit 0에 cin을 접어 넣는 MAJI를 지나고, bit 1, 3, 7, 15의 black cell을 level마다 하나씩 거쳐 cout에 도착한다.

@table 표 5. N = 16 ks critical path 손계산과 `sim/ks_16.txt` 비교.
| 단계 | cell | C_load | gh | p | d | report |
| bit 0 fold | MAJI | 3 | 1 | 4 | 5 | 5.00 |
| bit 0 G | INV | 36 | 12 | 1 | 13 | 13.00 |
| level 0, bit 1 | AOI21 + INV | 3, 30 | 1, 10 | 7/3, 1 | 3.33 + 11 | 3.33, 11.00 |
| level 1, bit 3 | AOI21 + INV | 3, 24 | 1, 8 | 7/3, 1 | 3.33 + 9 | 3.33, 9.00 |
| level 2, bit 7 | AOI21 + INV | 3, 18 | 1, 6 | 7/3, 1 | 3.33 + 7 | 3.33, 7.00 |
| level 3, bit 15 | AOI21 + INV | 3, 12 | 1, 4 | 7/3, 1 | 3.33 + 5 | 3.33, 5.00 |
| 합계 | | | | | 63.33 | 63.33 |

delay 대부분은 INV 단에서 나오고, INV load는 fanout에서 나온다. G0를 내보내는 INV는 s1의 XOR2(12)와, bit 0을 아래 operand로 쓰는 level별 AOI21 네 개의 b 입력(4 × 6 = 24)을 구동한다. 합은 36이다. 경로의 다음 node는 구동할 AOI21이 하나씩 줄어서 load가 30, 24, 18로 줄고, 마지막에는 output pin의 12가 된다. 합계 63.33 τ는 report와 정확히 같다.

같은 계산으로 N = 64에서 `sk`가 느린 이유도 나온다. `sk`의 critical path에서는 INV load가 늘어나는 폭이 level마다 두 배가 된다. 18, 24, 36, 60, 108을 거쳐 level 4, bit 31에서 204가 된다. 이 node는 AOI21 b 입력 32개(32 × 6 = 192)와 XOR2 하나(12)를 구동한다. effort delay가 204 / 3 = 68이라 이 단 하나가 69 τ로, 194 τ 경로의 약 3분의 1이다. Sklansky는 level 수가 최소지만, buffer와 sizing이 없는 모델에서는 N/2 + 1의 fanout 비용이 `bk`의 추가 level 비용보다 크다. 그래서 `sk`(194 τ)가 `bk`(163.33 τ)보다 느리다.

## 7. Lecture 13 slide 37과 비교

slide 37은 주요 prefix network의 cell 수를 정리한다. 내가 구한 정확한 식은 slide의 근사식과 맞고, 측정한 cell 수는 모든 폭에서 내 식과 일치한다.

@table 표 6. Prefix network의 결합 cell(AOI21) 수.
| adder | slide 37 | 정확한 식 | N = 16 | N = 32 | N = 64 |
| bk | 약 2N | 2N − 2 − log2 N | 26 | 57 | 120 |
| sk | 0.5 N log2 N | (N/2) log2 N | 32 | 80 | 192 |
| ks | 약 N log2 N | N log2 N − N + 1 | 49 | 129 | 321 |
| hc | 없음 | (N/2) log2 N | 32 | 80 | 192 |
| lf | 없음 | (N/4) log2(N/2) + N − 1 | 27 | 63 | 143 |
| kn | 없음 | ks와 같음 | 49 | 129 | 321 |

@table 표 7. N = 64에서 logic level, 최대 fanout, static delay. delay 순으로 정렬했다.
| 설계 | logic level | 최대 fanout | static delay (τ) |
| ks | log2 N = 6 | 2 | 102 |
| hc | log2 N + 1 = 7 | 2 | 110 |
| kn | log2 N = 6 | 3 | 118 |
| lf | log2 N + 1 = 7 | N/4 + 1 | 152.33 |
| bk | 2 log2 N − 1 = 11 | 2 | 163.33 |
| sk | log2 N = 6 | N/2 + 1 | 194 |
| cla | group carry N/4개 직렬 | | 257 |
| csel | mux N/4개 직렬 | | 286 |
| cinc | N/4 + 2 | | 294 |
| rca | N − 1 | | 766 |
| skip | N/4 + 5 | | static 924, 관측 298 |

결과는 slide의 결론과 맞는다. tree 구조 adder가 group adder보다 빠르고, N이 클수록 차이가 커진다. N = 64에서 prefix adder 6종은 모두 group adder 4종보다 빠르다. slide로 예측할 수 없는 순위는 `sk` 하나다. level 수만 보면 Sklansky는 Kogge-Stone만큼 빨라야 한다. 이 모델에서는 fanout이 delay에 바로 들어가기 때문에 `sk`가 `bk`보다 느려졌다. `kn`은 마지막 level에서 한 node의 lateral fanout이 2라서 `ks`보다 조금 느리다. 실제 칩이라면 `kn`은 `ks`의 절반 정도 wiring track만 쓰지만, 이 모델에는 wire가 없어서 그 장점이 드러나지 않는다.

## 8. 모델의 한계

실제 칩에서 순위를 바꿀 수 있는 효과 몇 가지가 이 모델에는 없다. wire capacitance가 없어서 `ks`의 N/2 길이 배선과 `sk`의 긴 fanout 배선이 비용 없이 계산된다. 이 점은 `ks`와 `kn`에 유리하다. 모든 gate가 unit size이고 buffer도 없어서 fanout이 큰 node를 큰 gate로 구동할 수 없다. fanout node만 키워도 `sk`와 `lf`의 delay는 크게 줄어든다. cell의 parasitic delay가 입력 pin과 관계없이 같아서 입력 순서를 바꿔도 효과가 없다. energy는 switching energy만 센다. glitch는 transition 수에 포함되지만 short-circuit 전류와 leakage는 모델에 없다. 공정, 전압, 온도 변동도 없다. static timer는 구조만 보므로 false path와 실제 경로를 구분하지 못한다. 5절에서 `skip`의 두 값이 다른 이유가 이것이다.

## 9. 정리

adder 10종 모두 기본 testbench를 N = 16, 32, 64에서 통과했고, `ks`는 2부터 17 사이에서 시험한 다른 폭에서도 모두 통과했다. N = 64에서 가장 빠른 설계는 102 τ의 `ks`이고, `hc`는 area 69%로 거의 같은 delay(110 τ)를 낸다. `ks` 경로를 손으로 계산한 값은 report의 63.33 τ와 정확히 같다. `sk` 경로를 보면 Sklansky는 level 수가 이미 최소라서, unit-size 모델에서는 fanout이 delay를 정한다. static timing과 simulation이 다른 설계는 `skip` 하나다. static 경로는 false path이고, N = 16에서 관측한 최악값 130 τ는 실제 경로를 손으로 계산한 값과 같다.
