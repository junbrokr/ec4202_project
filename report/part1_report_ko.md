# EC4202 Term Project Part 1. Gate-Level Adder 설계와 비교

@meta Junhyung Park | EC4202 Digital Integrated Circuits | Part 1 보고서

## 1. 개요

Part 1에서는 Verilog로 gate-level adder 10종을 구현했다. Group adder는 carry-skip `skip`, carry-lookahead `cla`, carry-select `csel`, carry-increment `cinc`이고, prefix adder는 Kogge-Stone `ks`, Sklansky `sk`, Brent-Kung `bk`, Han-Carlson `hc`, Ladner-Fischer `lf`, Knowles `kn`이다. 과제 키트의 ripple-carry adder `rca`를 기준 회로로 삼아 carry를 전달하는 방식에 따라 delay와 area, 연산당 energy가 어떻게 달라지는지 비교했다.

Delay는 과제 simulator의 logical effort 모델 d = gh + p를 따른다. 모든 cell이 unit size이므로 입력 capacitance는 3g이고, h = C_{load}/(3g)를 대입하면 effort delay gh는 C_{load}/3이다. 이 모델에서 `INV`의 입력 capacitance는 3, `AOI21`의 `b` 입력은 6, `XOR2`의 입력과 output pin load는 각각 12다. Critical path에 등장하는 cell의 parasitic delay p는 `INV`가 1, `AOI21`이 7/3, `MAJI`와 `MUX2I`, `XOR2`가 각각 4다. Area는 transistor width의 합으로 계산한다. Energy는 각 node에서 (transition 수 / 2)(C_{load} + C_{par})를 계산해 더하고 random 연산 2000회의 평균을 낸다.

논리 연산에는 `lib/cells.v`의 cell과 `lib/fa.v`의 `fa`, `ha`만 사용할 수 있다. `assign`은 기존 wire를 연결하거나 상수를 묶는 데만 썼다. 각 adder는 `parameter N`을 받아 `generate`에서 bit와 level에 필요한 cell을 배치한다. 과제 키트의 `lib/`와 `tb/`는 그대로 사용했다.

## 2. 구현

### 2.1 Group adder

Group adder 4종은 입력을 4-bit씩 나누므로 group 수는 K = N/4다. `skip`, `cla`, `csel`은 같은 형태의 ripple bit를 각자 구현한다. 각 bit에서 propagate p_i = a_i XOR b_i를 한 번 계산해 ripple bit에 넘긴다. Ripple bit는 p_i와 carry c_i를 `XOR2`에 넣어 sum을 구하고, `MAJI` 뒤에 `INV`를 붙여 carry-out을 만든다. `csel`처럼 한 bit에 ripple chain 두 개를 두어도 두 chain이 같은 p_i를 쓴다. `skip`과 `cla`의 group propagate P = p_0 p_1 p_2 p_3는 `NAND2` 두 개의 출력을 `NOR2`에 연결해 구한다.

`skip`에서는 각 group의 carry-in에서 ripple을 시작한다. P = 1이면 group의 4개 bit가 모두 carry를 전달하므로 `MUX2I`가 carry-in을 고른다. P = 0이면 group 내부의 ripple carry-out을 고른다. `MUX2I`가 선택한 값을 반전하므로 뒤에 `INV`를 붙여 다음 group의 carry-in을 만든다. 이 연결은 `skip.v`의 파일 머리말과 13강 슬라이드 18, 19의 구조를 따른다.

`cla`는 group carry-in이 도착하기 전에 group generate G = g_3 + p_3(g_2 + p_2(g_1 + p_1 g_0))를 구한다. 이 식에는 `AO21` 3개를 쓰고, 각각을 `AOI21`과 `INV`로 구현한다. Group 사이에서는 c_{k+1} = G + P c_k를 계산하는 `AO21` 하나만 거친다. 각 group의 sum은 c_k를 시작점으로 삼아 내부에서 ripple로 구한다.

`csel`의 group 0은 `cin`에서 시작하는 ripple chain 하나로 계산한다. 그 뒤의 group은 carry-in을 0과 1로 각각 가정해 두 chain을 동시에 계산한다. 실제 carry-in이 도착하면 `MUX2I`와 `INV` 쌍이 sum 4개와 carry-out을 각각 고른다. Group 0을 지난 carry는 이후 group마다 carry-out을 고르는 mux 하나를 거친다.

`cinc`는 group의 시작 bit를 j라 할 때 각 bit i까지의 G(i:j)와 P(i:j)를 ripple prefix로 먼저 구한다. Group 0에서는 bit 0의 generate에 `MAJI`와 `INV`로 `cin`을 반영한다. 이후 group은 carry-in을 0으로 두고 구한 결과에 G(i:0) = G(i:j) + P(i:j) G(j−1:0)을 적용한다. 같은 group 안의 gray cell은 모두 이전 group의 마지막 carry를 입력으로 받으므로 병렬로 계산한다. Group 사이에서는 보정한 carry가 차례로 넘어간다.

### 2.2 Prefix adder

Prefix adder 6종은 bit별 propagate와 generate를 만드는 단, prefix network, sum을 만드는 단을 공유한다. 처음에는 `XOR2`로 p_i를, `NAND2`와 `INV`로 g_i를 구한다. Bit 0에는 `MAJI`와 `INV`를 써서 G_0 = maj(a_0, b_0, cin)을 계산한다. 이때 `cin`을 bit 0에 반영하므로 별도의 prefix level이 필요 없다. Black cell은 `AOI21`과 `INV`로 G = G_{hi} + P_{hi} G_{lo}를, `NAND2`와 `INV`로 P = P_{hi} P_{lo}를 구한다. Gray cell에 해당하는 위치에서는 simulator가 쓰지 않는 P 출력의 논리를 제거한다. 마지막 단에서 `XOR2`가 s_i = p_i XOR G(i−1:0)과 s_0 = p_0 XOR cin을 구하고, G(N−1:0)을 `cout`에 연결한다.

구조마다 달라지는 부분은 level 수와 각 level에서 참조할 lower operand의 index다. `ks`는 `generate`에서 i ≥ 2^l 조건을 검사해 결합 여부를 정하며, level 수에는 `$clog2(N)`을 사용한다. 나머지 5종은 `lo(l, i)`가 lower operand의 index를 반환하도록 짰다. 반환값이 −1인 자리에서는 `assign`으로 앞 level의 wire를 이어 쓴다. 이 방식으로 입력과 출력의 구조를 공통으로 두고 prefix network의 결합 규칙을 바꿀 수 있었다.

@table 표 1. Prefix network의 결합 규칙. L = log2 N은 표의 비교 대상인 2의 거듭제곱 폭에 적용한다. 결합 cell 수는 prefix network의 `AOI21` 수다.
| adder | level 수 | level l에서 참조하는 lower operand | 결합 cell 수 |
| `ks` | L | i ≥ 2^l이면 i − 2^l | N L − N + 1 |
| `sk` | L | 크기 2^(l+1)인 block에서 하위 절반의 마지막 bit | (N/2) L |
| `bk` | 2L − 1 | up-sweep에서 block 끝을 결합하고 down-sweep에서 중간을 채움 | 2N − 2 − L |
| `hc` | L + 1 | 홀수 bit에 Kogge-Stone을 적용하고 마지막 level에서 짝수 bit를 i − 1과 결합 | (N/2) L |
| `lf` | L + 1 | 홀수 bit에 Sklansky를 적용하고 마지막 level에서 짝수 bit를 i − 1과 결합 | (N/4) log2(N/2) + N − 1 |
| `kn` | L | Kogge-Stone과 같은 규칙을 쓰되 마지막 level에서 인접한 bit 쌍이 lower operand를 공유 | N L − N + 1 |

![N = 8의 Kogge-Stone prefix network. 짙은 원은 bit i가 i − 2^l과 결합하는 자리이고 회색 점은 앞 level의 값을 그대로 넘기는 자리다.](fig/ks_tree.png|4.6)

표 1의 결합 규칙에 따라 level별로 cell 수를 세면 netlist의 `AOI21` 수를 구할 수 있다. 예를 들어 `ks`는 level l에서 N − 2^l개를 배치한다. 각 폭에서 실제 netlist의 수와 대조한 결과는 7절의 표 6에 적었다.

## 3. 기능 검증

과제 testbench의 기본 설정으로 회로마다 directed vector 6개와 random vector 2000개를 넣었다. `tools/check.sh`는 각 로그에 `functional errors : 0 (PASS)`가 있는지, `ERROR`나 `WARNING`, combinational loop 메시지가 없는지 검사한다. `tools/sweep.sh`로 기준 회로를 포함한 11종을 N = 16, 32, 64에서 병렬로 실행했다. 총 33회가 모두 통과했다. 예를 들어 `ks`의 N = 16 로그에서 최대 delay를 낸 directed vector는 `a=ffff b=0000 cin=1`이다. 모든 bit의 propagate가 1이어서 `cin`의 변화가 `cout`까지 이어진다.

![N = 16에서 회로 11종을 검증한 결과. 각 `sim/<design>_16.txt` 로그의 첫 부분을 모았다.](fig/pass_N16.png|6.3)

`skip`과 `cla`의 초기 구현에서는 group 경계의 carry와 group 내부 ripple의 끝을 같은 wire에 연결했다. 두 곳에서 같은 wire를 구동하자 simulator가 undriven input을 보고했다. Group마다 local carry vector를 두어 내부 ripple을 group 경계의 carry와 분리했다. Part 2의 multiplier는 `ks`를 final adder로 쓰고 2의 거듭제곱이 아닌 폭에서도 인스턴스화한다. 그래서 N = 2, 3, 4, 5, 7, 8, 12, 17을 따로 시험했고 모두 통과했다.

## 4. 측정 결과

표 2부터 표 4까지의 static delay는 static timing이 netlist 구조에서 찾은 최장 경로의 delay다. Sim delay는 testbench가 vector 2006개를 순서대로 넣으며 관측한 최대 delay다. `skip`을 제외한 10종에서 두 값의 차이는 반올림 오차 범위인 0.01 τ 이하다.

@csv 16 표 2. N = 16의 측정 결과
@csv 32 표 3. N = 32의 측정 결과
@csv 64 표 4. N = 64의 측정 결과

![N = 16의 area와 static delay. 세로축은 로그 눈금이다.](../results/delay_area_N16.png|5.2)

![N = 32의 area와 static delay](../results/delay_area_N32.png|5.2)

![N = 64의 area와 static delay](../results/delay_area_N64.png|5.2)

N = 16, 32, 64에서 `rca`의 static delay는 190, 382, 766 τ다. Carry가 bit마다 순서대로 넘어가므로 폭이 두 배가 될 때 delay도 거의 두 배가 된다. Group adder의 delay는 대체로 직렬로 연결한 group 수 N/4를 따라 증가한다. `cla`에서는 109, 158.33, 257 τ로 늘었다. Prefix adder는 폭을 두 배로 늘릴 때 prefix level 수가 한 단씩 늘어 delay 증가 폭이 작다. `ks`의 static delay는 63.33, 81.67, 102 τ로 폭이 두 배가 될 때마다 약 19 τ씩 늘었다. `rca`의 delay를 그 폭에서 가장 빠른 `ks`의 delay로 나누면 N = 16에서는 약 3배, N = 64에서는 약 7.5배다.

N = 64에서 area는 `rca`가 가장 작고 `skip`, `cinc`, `bk`, `cla`, `lf`, `csel` 순으로 늘어난다. 그다음은 area가 같은 `sk`와 `hc`이고, `ks`와 `kn`이 같은 값으로 가장 크다. Area와 static delay를 동시에 줄일 수 있는 다른 회로가 없는 설계는 `rca`, `cinc`, `bk`, `lf`, `hc`, `ks`다. `cla`와 `csel`은 둘 다 `bk`보다 area가 크면서 느리다. `sk`와 `kn`은 각각 같은 area의 `hc`와 `ks`보다 느리다. `skip`은 static delay를 기준으로 하면 `rca`보다 area가 크고 delay도 길다. 관측값 298 τ를 쓰면 area와 delay 모두에서 `rca`와 `cinc` 사이에 놓인다. `hc`는 area 9057로 `ks`의 13056 중 약 69%를 쓰며, delay는 110 τ로 `ks`의 102 τ보다 약 8% 길다. Delay를 이 정도까지 허용할 수 있다면 `hc`를 택해 area를 줄일 수 있다.

Area와 energy의 순서는 대체로 비슷하다. Cell 수와 각 cell이 구동하는 capacitance가 두 지표에 함께 영향을 주기 때문이다. N = 64에서 연산당 energy는 `rca`의 1912.7부터 `kn`의 4687.8 C V_{DD}^2까지 분포한다. `ks`와 `kn`은 한 번 덧셈할 때 `rca`의 약 2.4배에 해당하는 energy를 쓴다. `sk`와 `hc`는 cell 수가 898개로 같고 area도 같지만, 연산당 output transition은 `sk`가 438.6회이고 `hc`가 419.6회다. Energy도 각각 3376.7과 3232.4 C V_{DD}^2로 `hc`가 약 4% 적게 쓴다. Cell 수와 area가 같은 `ks`와 `kn`의 energy 차이는 약 0.3%다.

같은 폭에서 group adder의 cell 수는 `skip`이 336개, `cla`가 528개, `cinc`가 562개, `csel`이 571개다. `rca`는 256개를 쓴다. `csel`은 group 0 이후에 ripple chain 두 개를 배치하므로 group adder 가운데 area가 8874로 가장 크고 energy도 3318.4 C V_{DD}^2로 가장 높다. `hc`는 이보다 적은 energy를 쓰고, `csel`의 static delay 286 τ는 `hc`의 110 τ의 2.6배다.

## 5. `skip`의 static timing과 simulation 차이

`skip`의 static delay는 N = 16, 32, 64에서 각각 228, 460, 924 τ다. 같은 폭에서 testbench가 관측한 최대 delay는 130, 186, 298 τ다. N = 16에서는 `skip`의 static delay가 `rca`의 190 τ보다 크다. 이 차이를 설명하려면 static timing이 고른 경로에서 각 group의 mux가 어느 입력을 읽는지 확인해야 한다.

Static timing은 모든 group에서 carry가 ripple bit 4개를 지나 `MUX2I`의 `a` 입력으로 들어가는 경로를 골랐다. 중간 group 하나에서 처음 3개 bit의 `MAJI`와 `INV`가 3 × (5 + 7) τ를 쓰고, 마지막 bit의 두 cell이 5 + 3 τ를 쓴다. Mux와 그 뒤 `INV`의 5 + 9 τ까지 더하면 58 τ다. 마지막 group은 `INV`가 load 12인 output pin을 구동하므로 54 τ다. 따라서 N = 16에서는 3 × 58 + 54 = 228 τ, N = 32에서는 7 × 58 + 54 = 460 τ, N = 64에서는 15 × 58 + 54 = 924 τ로 로그의 값과 일치한다.

Group의 carry-in이 ripple bit 4개를 모두 지나려면 p_0 = p_1 = p_2 = p_3 = 1이어야 한다. 이때 P = 1이므로 `MUX2I`는 `b` 입력에 들어온 group carry-in을 고른다. `a` 입력의 ripple carry-out을 고르는 P = 0에서는 한 bit 이상이 carry를 generate하거나 kill하므로 group carry-in의 변화가 ripple 끝까지 이어지지 않는다. 따라서 group에 들어온 carry가 ripple 전체를 지난 뒤 `a` 입력으로 나가는 구간은 false path다. Group 안에서 새 carry를 만들면 P = 0이어도 그 carry는 남은 bit를 ripple로 지나 `a` 입력에서 다음 group으로 이어질 수 있다.

N = 16에서 최대 delay를 기록한 입력은 `a=ffff b=0001 cin=0`이다. Bit 0에서 carry를 만들고 group 0의 나머지 bit가 전달한다. Group 0은 P = 0이므로 mux가 ripple 출력을 고른다. Group 1과 2는 P = 1이므로 각 mux가 carry-in을 바로 넘긴다. 마지막 group에서 가장 높은 bit의 sum을 구할 때는 carry가 다시 ripple bit 3개를 지나 `XOR2`에 닿는다. 이 경로는 13강 슬라이드 18, 19의 carry-skip delay 계산과 같은 형태다. Group 0의 58 τ, 중간의 2 × 14 τ, 마지막 group의 3 × 12 + 8 τ를 더하면 130 τ다. 중간 group의 14 τ는 `MUX2I`의 5 τ와 load 24를 구동하는 `INV`의 9 τ를 합한 값이다. N = 16에서 32로 늘리면 중간 group 4개에 56 τ가, N = 32에서 64로 늘리면 8개에 112 τ가 더해진다. 손계산으로도 186, 298 τ를 얻는다.

Testbench는 직전 vector에서 새 vector로 입력을 바꾼 시점부터 출력이 마지막으로 바뀐 시점까지 잰다. 130 τ는 이렇게 측정한 2006회의 최댓값이며, 가능한 입력 전이를 전수 검사하지 않았으므로 최대 delay의 상한으로 확정할 수 없다. 이 simulator의 static timing은 mux의 선택 조건을 검사하지 않아 위의 false path를 포함한다. 실제 timing 분석에서는 이 경로를 timing exception으로 지정할 수 있다. Group carry를 G + P c로 계산하면 ripple 출력을 고르는 mux 구간 자체가 사라지며, 이 방식이 이 프로젝트의 `cla`다.

## 6. Critical path 손계산

N = 16에서 `ks`의 critical path는 입력 `a[0]`에서 출발한다. Bit 0의 `MAJI`와 `INV`가 `cin`을 포함한 G_0을 만든다. 이후 level마다 black cell의 generate 경로를 한 번씩 거치며 bit 1, 3, 7, 15 순으로 carry 범위를 넓혀 `cout`에 닿는다.

@table 표 5. N = 16의 `ks` critical path 손계산과 `sim/ks_16.txt` 비교
| 구간 | cell | C_{load} | gh | p | d | 로그 |
| bit 0에 `cin` 반영 | `MAJI` | 3 | 1 | 4 | 5 | 5.00 |
| bit 0의 G | `INV` | 36 | 12 | 1 | 13 | 13.00 |
| level 0, bit 1 | `AOI21` + `INV` | 3, 30 | 1, 10 | 7/3, 1 | 3.33 + 11 | 3.33, 11.00 |
| level 1, bit 3 | `AOI21` + `INV` | 3, 24 | 1, 8 | 7/3, 1 | 3.33 + 9 | 3.33, 9.00 |
| level 2, bit 7 | `AOI21` + `INV` | 3, 18 | 1, 6 | 7/3, 1 | 3.33 + 7 | 3.33, 7.00 |
| level 3, bit 15 | `AOI21` + `INV` | 3, 12 | 1, 4 | 7/3, 1 | 3.33 + 5 | 3.33, 5.00 |
| 합계 | | | | | 63.33 | 63.33 |

이 경로에서는 `INV`의 delay가 큰 비중을 차지한다. G_0을 내보내는 `INV`는 s_1을 구하는 `XOR2` 입력에 load 12를, bit 0을 lower operand로 참조하는 `AOI21`의 `b` 입력 4개에 4 × 6 = 24를 구동한다. 따라서 load는 36이고 delay는 36/3 + 1 = 13 τ다. 이후에는 해당 node를 lower operand로 쓰는 `AOI21`이 한 개씩 줄어 load가 30, 24, 18로 내려간다. 마지막 `INV`에는 output pin load 12만 걸린다. `AOI21`의 delay를 단계별로 반올림하기 전 값인 1 + 7/3으로 두고 합산하면 63.33 τ가 나오며 로그와 일치한다.

`sk`의 N = 64 critical path에서는 반대 방향으로 load가 변한다. 마지막 level에 들어가기 전까지 `INV`의 load는 18, 24, 36, 60, 108, 204 순으로 커진다. Level 4의 bit 31을 구동하는 `INV`는 `AOI21`의 `b` 입력 32개와 `XOR2` 입력 하나를 맡는다. Load는 32 × 6 + 12 = 204이고 effort delay는 204/3 = 68 τ다. Parasitic delay를 더하면 이 `INV` 하나에서 69 τ가 걸려 전체 194 τ의 약 3분의 1을 차지한다. Unit-size cell만 쓰는 모델에서는 이처럼 큰 fanout이 걸린 node의 delay가 누적된다. 그래서 prefix level 수가 더 많은 `bk`도 163.33 τ로 `sk`보다 빠르다.

## 7. 13강 슬라이드 37과 비교

슬라이드 37은 주요 prefix network의 결합 cell 수를 제시한다. `sk`는 슬라이드의 식과 정확히 일치한다. `bk`와 `ks`는 level별 cell을 합산하면 슬라이드의 근사식에 작은 보정항이 붙는다. N = 16, 32, 64에서 netlist의 `AOI21` 수를 세어 보니 표 6의 정확한 식과 모두 일치했다.

@table 표 6. Prefix network의 결합 cell(`AOI21`) 수
| adder | 슬라이드 37 | 정확한 식 | N = 16 | N = 32 | N = 64 |
| `bk` | 약 2N | 2N − 2 − log2 N | 26 | 57 | 120 |
| `sk` | 0.5 N log2 N | (N/2) log2 N | 32 | 80 | 192 |
| `ks` | 약 N log2 N | N log2 N − N + 1 | 49 | 129 | 321 |
| `hc` | | (N/2) log2 N | 32 | 80 | 192 |
| `lf` | | (N/4) log2(N/2) + N − 1 | 27 | 63 | 143 |
| `kn` | | N log2 N − N + 1 | 49 | 129 | 321 |

@table 표 7. N = 64의 logic level, 구조상 최대 fanout, static delay
| adder | logic level | 최대 fanout | static delay (τ) |
| `ks` | log2 N = 6 | 2 | 102 |
| `hc` | log2 N + 1 = 7 | 2 | 110 |
| `kn` | log2 N = 6 | 3 | 118 |
| `lf` | log2 N + 1 = 7 | N/4 + 1 | 152.33 |
| `bk` | 2 log2 N − 1 = 11 | 2 | 163.33 |
| `sk` | log2 N = 6 | N/2 + 1 | 194 |
| `cla` | group carry N/4개 직렬 | | 257 |
| `csel` | mux N/4개 직렬 | | 286 |
| `cinc` | N/4 + 2 | | 294 |
| `rca` | N − 1 | | 766 |
| `skip` | N/4 + 5 | | 924 (sim 298) |

N = 64에서 prefix adder 6종은 모두 group adder 4종보다 빠르다. 폭이 커질수록 group 사이에 직렬로 거치는 단계가 prefix level보다 빠르게 늘어나므로 두 계열의 delay 차이도 커진다. 같은 prefix 계열 안에서는 level 수가 같아도 delay가 다르다. `sk`와 `ks`는 모두 6 level이지만, `sk`에서는 한 node의 출력을 block의 상위 절반이 함께 받아 부하가 커진다. 표 7의 fanout은 prefix 구조의 level별 연결을 기준으로 한 값이다. 실제 gate 부하를 구할 때는 6절의 G_0처럼 pass-through가 같은 wire로 이어 주는 여러 level의 입력도 함께 센다.

`kn`은 마지막 level에서 인접한 bit 쌍이 lower operand를 공유해 lateral fanout이 2로 늘어난다. `ks`와 level 수와 결합 cell 수가 같아도 이 부하 때문에 N = 64에서 delay가 118 τ로 `ks`의 102 τ보다 길다. `kn`의 배선 track 수는 구조상 `ks`의 약 절반이지만, 현재 모델은 배선 비용을 계산하지 않으므로 그 차이가 측정 결과에 드러나지 않는다.

## 8. 모델의 한계

이 모델은 배선 capacitance를 계산하지 않는다. `ks`의 N/2개 배선 track이나 `sk`의 긴 fanout 배선에서 생기는 부하가 빠져 있어 `ks`와 `kn`의 delay를 실제 chip과 직접 비교하기 어렵다. Cell은 모두 unit size이고 buffer도 두지 않았다. 실제로 `sk`와 `lf`에서 fanout이 큰 node에 buffer를 넣거나 driver 크기를 키우면 delay가 줄 수 있다. Parasitic delay는 cell마다 고정값이므로 입력 pin을 바꿔 연결해도 이 모델의 p는 그대로다.

Energy는 switching 성분만 계산하며 glitch는 transition 수에 포함한다. Short-circuit current와 leakage는 계산에서 빠진다. 공정, 전압, 온도 변화도 반영하지 않는다. Static timing은 구조상의 연결만 따라가므로 `skip`처럼 mux 선택 조건에 따라 막히는 경로도 delay에 포함한다. 그래서 배선이나 gate 크기를 바꿀 수 있는 실제 설계에서는 area와 delay의 순서가 달라질 수 있다.

## 9. 정리

구현한 10종은 N = 16, 32, 64에서 기본 testbench를 통과했다. `ks`는 폭 2부터 17 사이에서 추가로 시험한 값에서도 통과했다. N = 64에서는 `ks`의 102 τ가 가장 짧았고, `hc`는 그 area의 약 69%로 110 τ를 기록했다. `ks`의 N = 16 경로는 손계산으로 63.33 τ를 재현했다. `sk`의 N = 64 경로는 level 수가 최소여도 큰 fanout을 한 `INV`가 맡으면 delay가 길어질 수 있음을 보여 준다. `skip`에서는 static timer가 mux의 false path를 포함했다. Testbench에서 N = 16의 최대값 130 τ를 기록한 입력 전이는 실제로 이어지는 carry 경로의 손계산과 일치했다.
