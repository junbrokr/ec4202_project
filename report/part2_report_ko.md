# EC4202 Term Project Part 2. | Gate-Level Booth Multiplier 설계와 비교

@meta 20225077 Junhyung Park | EC4202 Digital Integrated Circuits | Part 2 보고서

## 1. 개요

Part 2에서는 N × N unsigned multiplier 3종을 gate level로 구현했다. `booth_naive`는 radix-4 Booth row의 부호를 bit 2N − 1까지 복사하고, `booth`는 같은 row에 sign-extension trick을 적용한다. `booth8`은 수업에서 다루지 않은 radix-8 Booth이며 encoder, selector, row 배치, 부호 처리를 직접 설계했다. 과제 키트의 `array_mult`를 기준 회로로 삼아 N = 8과 16에서 delay, area, energy를 비교했다.

세 회로는 모두 partial-product row만 만든다. Row의 합은 키트가 제공하는 `pp_reduce`가 계산한다. `pp_reduce`는 3:2 carry-save tree로 row 3개를 2개로 줄이는 level을 반복하고 남은 2개 row를 Part 1의 `ks`(폭 2N)로 더한다. 따라서 row 수가 tree의 level 수를 정하고 row를 만드는 회로의 delay가 tree 앞에 그대로 더해진다. Delay와 area, energy의 정의는 Part 1과 같다. Delay는 d = gh + p이고 unit-size cell의 입력 capacitance는 3g다. 이 보고서에 등장하는 cell의 입력 capacitance는 `NOR2` 5, `AOI22` 6, `XOR2`와 `XNOR2` 12다.

## 2. Radix-4 Booth 구현

### 2.1 Encoder와 selector

Row i는 x의 3 bit (x_{2i+1}, x_{2i}, x_{2i−1})를 보고 digit을 {0, ±1, ±2} 중에서 정한다. x_{−1} = 0이다. Encoder는 row마다 하나씩 두며 SINGLE = x_{2i} XOR x_{2i−1}, DOUBLE = (x_{2i+1} XOR x_{2i}) · ¬SINGLE, NEG = x_{2i+1}을 만든다. SINGLE은 `XOR2` 하나면 된다. DOUBLE은 `XNOR2`로 ¬(x_{2i+1} XOR x_{2i})를 구한 뒤 SINGLE과 함께 `NOR2`에 넣어 얻는다. NEG는 입력 pin을 그대로 쓴다.

Selector는 bit마다 하나씩 두고 pp_j = (y_j · SINGLE + y_{j−1} · DOUBLE) XOR NEG를 j = 0 … N에서 계산한다. `AOI22`가 괄호 안의 반전값을 만들고 `XNOR2`가 NEG와 결합한다. ¬m과 NEG의 XNOR는 m XOR NEG와 같다. y_{−1}과 y_N은 상수 0으로 연결했고 simulator의 constant propagation이 해당 입력을 정리한다.

### 2.2 Row 배치와 `booth_naive`

Row i의 pp_j는 weight 2i + j에 놓인다. NEG = 1인 row는 비트를 반전한 값이므로 LSB에 1을 더해야 한다. 이 1은 다음 row i + 1의 weight 2i에 넣는다. Row i + 1은 weight 2i + 2부터 시작하므로 weight 2i는 비어 있다. x가 unsigned이므로 x_N = x_{N+1} = 0이고, 마지막 row N/2의 digit은 x_{N−1}이 된다. 마지막 row는 `NAND2`와 `INV`로 만든 x_{N−1} · y_j를 weight N부터 배치하고 row N/2 − 1의 NEG를 weight N − 2에 둔다. 총 row 수는 N/2 + 1이다.

Row 값의 범위는 −2Y부터 2Y까지라 N + 2 bit two's complement로 표현해야 한다. `booth_naive`는 부호 s = NEG를 weight 2i + N + 1부터 2N − 1까지 모두 복사한다. 복사는 wire 연결이라 cell이 늘지 않는다. 대신 복사한 bit마다 `pp_reduce`의 full adder가 상수가 아닌 입력을 받는다.

### 2.3 Sign-extension trick과 `booth`

부호 bit의 weight를 q라 하면 −s · 2^q = s̄ · 2^q − 2^q다. 각 row에서 부호 자리에 s̄를 두고, 상수 −2^q를 모두 더해 미리 계산한다. Row 0의 부호 자리는 q_0 = N + 1이고 row i의 부호 자리는 q_i = q_0 + 2i다. 상수를 정리하면 row 0에는 weight q_0, q_0 + 1, q_0 + 2에 s, s, s̄를 두고, row i > 0에는 weight q_i, q_i + 1에 s̄와 1을 둔다. 2N 이상의 bit는 버린다. 강의자료 Lecture 14(Datapath)의 slide 32에서 유도하고 slide 33에 정리한 배치와 같다. 프로젝트 가이드는 이 슬라이드를 lecture 15, slide 29–30으로 표기한다.

`booth`는 `booth_naive`와 encoder, selector, row 수가 같고 부호 자리의 연결만 다르다. s̄를 만드는 `INV`가 row마다 하나 추가되지만 부호 복사 대신 상수 1과 빈 자리가 들어가 `pp_reduce`의 full adder 일부가 constant propagation으로 줄어든다.

## 3. Radix-8 Booth 설계 (`booth8`)

그림 1은 `booth8`의 전체 구조다. x는 row마다 하나씩 둔 encoder로 들어가 선택 신호를 만든다. y는 wire shift로 Y, 2Y, 4Y가 되고, 3Y만 adder 하나로 따로 만든다. Selector는 bit마다 다섯 값 중 하나를 골라 NEG를 적용한다. Row 단계에서는 앞 row의 NEG와 부호 bit를 붙인다. 이렇게 만든 R개 row를 kit의 `pp_reduce`가 더한다. 빨간 선은 N = 16에서 static timing의 critical path다(6.3절). 각 블록은 3.1절부터 차례로 설명한다.

### 3.1 Digit과 row 수

Row i는 x의 4 bit (x_3, x_2, x_1, x_0) = (x_{3i+2}, x_{3i+1}, x_{3i}, x_{3i−1})를 보고 digit d = −4x_3 + 2x_2 + x_1 + x_0을 정한다. d는 {0, ±1, ±2, ±3, ±4} 중 하나이고 row 간격은 3 bit다. x는 unsigned이므로 가장 높은 row의 x_3가 항상 0이어야 마지막 digit이 음수가 되지 않는다. 그래서 row 수를 R = ⌈(N + 1)/3⌉로 정하고 x의 N 이상 bit를 0으로 채웠다. 이 R에서는 3R − 1 ≥ N이 성립해 가장 높은 row의 NEG가 상수 0이다. NEG를 받을 row를 따로 둘 필요가 없다. N = 8에서 R = 3, N = 16에서 R = 6이다. 같은 폭에서 radix-4 Booth는 5개와 9개, array는 8개와 16개를 쓴다.

![`booth8`의 block diagram. Encoder와 selector는 강의자료의 Booth hardware 그림과 같은 형식으로 그렸다. 빨간 선은 N = 16의 static timing critical path다.](fig/booth8_block.png|5.6)

### 3.2 Encoder

a = x_2 XOR x_3, b = x_1 XOR x_3, c = x_0 XOR x_3으로 두면 digit의 크기는 |d| = 2a + b + c다. x_3 = 0이면 식이 그대로 성립한다. x_3 = 1이면 |d| = 4 − (2x_2 + x_1 + x_0)이고, 이는 각 bit를 반전한 2(1 − x_2) + (1 − x_1) + (1 − x_0)과 같다. e = b XOR c = x_1 XOR x_0이라 하면 다섯 개의 선택 신호는 다음과 같다.

@table 표 1. `booth8`의 encoder 출력. e = x_1 XOR x_0, a = x_2 XOR x_3이다.
| 신호 | 조건 | 논리식 | cell |
| ONE | d = ±1 | ¬a · e | `NOR2`(a, ¬e) |
| TWO | d = ±2 | ¬e · (x_2 XOR x_1) | `NOR2`(e, ¬(x_2 XOR x_1)) |
| THREE | d = ±3 | a · e | `NOR2`(¬a, ¬e) |
| FOUR | d = ±4 | ¬e · a · ¬(x_2 XOR x_1) | `NOR3`(e, ¬a, x_2 XOR x_1) |
| NEG | x_3 = 1 | x_3 | 입력 pin |

TWO의 식은 e = 0일 때 b = c이므로 |d| = 2a + 2b에서 a와 b 중 하나만 1인 경우다. a XOR b = x_2 XOR x_1이라 x_3가 식에서 빠진다. FOUR는 a = b = 1인 경우이고, 이때 x_2와 x_1은 모두 x_3의 반대값이라 서로 같다. Encoder는 row마다 `XOR2` 3개, `XNOR2` 3개, `NOR2` 3개, `NOR3` 1개를 쓴다. 0000과 1111은 ONE, TWO, THREE, FOUR가 모두 0이다. 1111은 d = 0이지만 NEG = 1이므로 row가 전부 1이 되고, 다음 row에서 1을 더해 0이 된다. 그래서 NEG의 조건은 d < 0이 아니라 x_3 = 1이다.

### 3.3 3Y와 selector

±4Y는 2-bit shift로, ±2Y는 1-bit shift로 만든다. 3Y = Y + 2Y는 shift로 만들 수 없으므로 폭 N + 1의 `ks`로 미리 계산한다. 입력은 {0, y}와 {y, 0}이고 결과는 N + 2 bit다. 3Y adder는 multiplier 전체에서 하나만 두고 모든 row가 공유한다.

Selector는 bit마다 pp_j = (y_j · ONE + y_{j−1} · TWO + 3Y_j · THREE + y_{j−2} · FOUR) XOR NEG를 j = 0 … N + 1에서 계산한다. `AOI22` 두 개가 항을 둘씩 묶고 `NAND2`가 두 출력을 합쳐 OR를 만든다. 마지막 `XOR2`가 NEG를 적용한다. 4Y가 N + 2 bit이므로 row마다 selector는 N + 2개다.

### 3.4 Row 배치와 부호 처리

Row i의 pp_j는 weight 3i + j에 놓이고, row i − 1의 NEG는 weight 3i − 3에 들어간다. Row 값의 크기는 4Y < 2^{N+2}이므로 부호 bit의 weight는 q_i = 3i + N + 2다. Radix-4와 같은 방법으로 −s · 2^q = s̄ · 2^q − 2^q를 쓰되, row 간격이 3 bit이므로 상수 정리 결과가 달라진다. Row i > 0에 s̄, 1, 1을 weight q_i, q_i + 1, q_i + 2에 두면 그 row는 −s · 2^{q_i} + 2^{q_{i+1}} − 2^{q_i}를 더한다. 부호가 있는 row 1부터 R − 2까지 이 항을 더하면 중간 항이 소거되고 2^{q_{R−1}} − 2^{q_1}이 남는다. q_{R−1} = N + 3R − 1 ≥ 2N이므로 첫 항은 2N bit 밖으로 버려진다. Row 0이 맡을 −s · 2^{q_0} + 2^{q_1}은 weight q_0부터 s, s, s, s̄를 둔 값과 같다. 마지막 row는 NEG가 0이라 부호 bit가 필요 없고, 같은 규칙을 적용해도 모든 bit가 2N 이상에 놓여 버려진다.

![N = 8의 `booth8` partial-product row. 오른쪽이 weight 0이다. 검은 점은 selector 출력, s와 s̄는 부호와 반전한 부호, 1은 상수다. 각 row 오른쪽에 떨어진 칸의 s는 앞 row의 NEG다. 표기는 강의자료의 sign extension 그림을 따랐다.](fig/booth8_dots_N8.png|5.6)

그림 2의 row 0은 selector 출력 10개(weight 0 … 9) 위에 s, s, s, s̄를 둔다. Row 1은 weight 0에 row 0의 NEG를, weight 3 … 12에 selector 출력을, 그 위에 s̄, 1, 1을 둔다. Row 2는 weight 3에 row 1의 NEG를 두고 weight 6 … 15에 selector 출력을 둔다. Row 2는 가장 높은 row라 부호 bit가 없다. 규칙대로 놓더라도 부호 자리가 weight 16이라 2N bit 밖으로 버려진다. 그림은 `tools/dot_diagram.py`가 `booth8_mult.v`와 같은 규칙으로 그렸다.

## 4. 기능 검증

회로마다 `tools/check.sh`로 testbench를 실행했다. 판정 기준은 `functional errors : 0 (PASS)`가 있고 `ERROR`나 `WARNING`, combinational loop 메시지가 없는 것이다. N ≤ 8에서는 testbench가 가능한 입력 쌍을 모두 넣고, 그보다 큰 N에서는 directed vector 5개와 random vector 500개를 넣는다.

@table 표 2. 기능 검증 범위. 34회 실행이 모두 통과했다.
| 회로 | 실행한 N | 입력 쌍 전수 검사 |
| `booth_naive` | 2, 4, 6, 8, 10, 12, 14, 16, 32 | N ≤ 8 |
| `booth` | 2, 4, 6, 8, 10, 12, 14, 16, 32 | N ≤ 8 |
| `booth8` | 4, 5, 6, … , 16, 32 | N ≤ 8 |
| `array` | 8, 16 | N = 8 |

평가에서 쓸 수 있는 N의 조건은 `booth_naive`와 `booth`가 짝수, `booth8`이 N ≥ 4다. 표 2는 이 조건의 N = 16까지를 모두 포함하고, 더 큰 폭으로 N = 32를 추가했다. `booth8`은 N mod 3에 따라 가장 높은 row에 들어가는 x의 bit 수가 달라지므로 N = 4부터 16까지 연속으로 시험했다.

![`run.bat <design> <N>`의 터미널 화면. 왼쪽이 N = 8, 오른쪽이 N = 16이고 위에서부터 `booth_naive`, `booth`, `booth8`이다. Critical path 목록 위까지 잘랐다.](fig/pass_part2.png|5.6)

## 5. 측정 결과

@table 표 3. N = 8과 16의 측정 결과. Energy의 단위는 C V_{DD}^2이고 전이/cell은 연산 한 번에 cell 출력이 바뀌는 평균 횟수다.
| 설계 | N | row | level | static (τ) | sim (τ) | cells | area | energy | 전이/cell |
| `array` | 8 | 8 | 4 | 141.67 | 141.67 | 501 | 5978 | 2470.2 | 0.51 |
| `booth_naive` | 8 | 5 | 3 | 177.00 | 173.33 | 444 | 6782 | 5025.2 | 1.16 |
| `booth` | 8 | 5 | 3 | 177.00 | 173.33 | 434 | 6392 | 4911.2 | 1.17 |
| `booth8` | 8 | 3 | 1 | 147.33 | 140.00 | 483 | 6370 | 3790.7 | 0.90 |
| `array` | 16 | 16 | 6 | 190.33 | 189.67 | 1975 | 25521 | 12184.1 | 0.61 |
| `booth_naive` | 16 | 9 | 4 | 237.67 | 234.00 | 1552 | 25573 | 22867.9 | 1.50 |
| `booth` | 16 | 9 | 4 | 237.67 | 234.00 | 1440 | 22605 | 21516.8 | 1.53 |
| `booth8` | 16 | 6 | 3 | 218.33 | 197.33 | 1574 | 22051 | 17672.2 | 1.22 |

![N = 8, 16의 area와 static delay. 점선은 7절의 개선안이다.](../results/delay_area_part2.png|6.0)

표 3의 level은 carry-save tree의 level 수다. Static delay는 netlist 구조의 최장 경로이고 sim delay는 testbench가 관측한 최대값이다. `booth8`의 N = 16에서 두 값의 차이가 21 τ로 가장 크고, 나머지 경우의 차이는 7.33 τ 이하다.

Static timing이 고른 최장 경로는 false path로 시작한다. 이 경로는 3Y adder의 bit 1에서 p_1이 첫 black cell의 P_1 · G_0 항으로 들어간다. 3Y adder는 b_0 = 0, c_in = 0이므로 G_0 = 0이고, 이 항은 어떤 입력에서도 출력을 바꾸지 못한다. Static timing은 경로를 활성화하는 입력이 있는지 확인하지 않으므로 이 경로를 최장 경로로 보고했다. 3Y의 bit 0은 carry 없이 y_0이므로 3Y >> 1 = (Y >> 1) + Y를 N bit `ks`로 계산하면 이 bit가 사라진다. 이렇게 바꾼 실험 회로(`report/exp/booth8_tp_mult.v`)의 static delay는 N = 16에서 210.33 τ, N = 8에서 142.33 τ였고, N = 16의 sim delay는 197.33 τ로 그대로였다. False path를 없앤 구조에서 static delay가 8 τ 줄었다. 다만 실험 회로는 3Y adder의 폭과 load가 다르고 최장 경로의 끝도 p_17에서 p_30으로 바뀌므로, 8 τ 전부를 false path의 몫으로 단정하지는 않는다. 남은 13 τ는 random vector 500개가 최장 경로를 활성화하지 못했거나 다른 false path가 남아 있어서 생긴다. 이 실험으로는 둘을 구분하지 못했다.

## 6. 단계별 분석

### 6.1 `array`에서 radix-4 Booth로

Radix-4 Booth는 row 수를 거의 절반으로 줄인다. N = 16에서 row는 16개에서 9개로, tree level은 6에서 4로 줄었다. Cell 수는 1975개에서 1440개로 27% 줄었고 area도 11% 줄었다. Full adder가 줄어든 만큼 selector와 encoder가 추가됐다. N = 8에서는 줄어든 full adder보다 추가된 `AOI22`와 `XNOR2`가 더 커서 `booth`의 area가 `array`보다 7% 크다.

Delay는 두 폭 모두에서 `booth`가 더 길다. N = 16에서 `array`는 190.33 τ, `booth`는 237.67 τ다. Tree level 2개를 줄여 약 40 τ를 아꼈다. 그런데 row를 만드는 데 걸리는 시간이 `array`의 12 τ에서 95.67 τ로 늘었다. 원인은 7절에서 다루는 encoder의 fanout이다.

Energy는 `booth`가 `array`의 약 1.8배(N = 16)에서 2배(N = 8)다. 전이/cell이 0.61에서 1.53으로 2.5배 늘었기 때문이다. `array`의 partial product는 AND라서 random 입력에서 출력이 1일 확률이 1/4이고, x_i나 y_j 중 하나가 0이면 다른 입력이 바뀌어도 출력이 그대로다. Booth selector는 마지막 단이 XOR라 입력 하나만 바뀌어도 출력이 바뀐다. SINGLE, DOUBLE, NEG가 서로 다른 시점에 도착하므로 selector 출력에 glitch가 생기고 이 glitch가 carry-save tree의 `XOR2`를 따라 퍼진다. Energy 계산은 glitch의 transition도 포함한다.

### 6.2 `booth_naive`에서 `booth`로

Sign-extension trick을 써도 두 회로의 static delay는 N = 8과 16에서 각각 177과 237.67 τ로 같다. Critical path가 row의 가운데 column(N = 16에서 weight 11)을 지나고, 이 경로의 cell과 load는 부호 처리와 관계없다.

크기와 energy는 줄었다. N = 16에서 cell은 1552개에서 1440개로 112개 줄었고, area는 11.6%, energy는 5.9% 줄었다. 줄어든 cell은 대부분 `pp_reduce`의 full adder다. `MAJI`가 151개에서 112개로, `XOR2`가 402개에서 324개로 줄었다. `booth_naive`에서는 부호 bit가 weight 2N − 1까지 이어져 높은 column의 full adder가 상수가 아닌 입력을 받는다. `booth`에서는 같은 자리에 상수 1과 빈 bit가 들어가므로 simulator가 constant propagation으로 cell 348개를 제거했다. `booth_naive`에서 제거된 cell은 220개다. N = 8에서는 부호를 복사하는 column이 적어 area 감소가 5.8%에 그쳤다.

### 6.3 Radix-4에서 radix-8로

`booth8`은 cell 수를 빼면 radix-4 Booth보다 모든 지표에서 나았다. N = 16에서 static delay는 237.67 τ에서 218.33 τ로 8%, area는 2.5%, energy는 18% 줄었다. N = 8에서는 row가 3개라 tree level이 하나뿐이고 delay가 17% 줄어 `array`의 141.67 τ에 근접했다. Cell 수는 selector가 bit마다 `AOI22` 두 개를 쓰고 3Y adder가 추가돼 N = 16에서 1440개에서 1574개로 늘었다. 그래도 area가 줄어든 것은 row 3개가 줄면서 큰 full adder(`XOR2` 2개, `MAJI`, `INV`)가 많이 빠졌기 때문이다.

`booth8`의 critical path는 encoder가 아니라 3Y adder를 지난다. N = 16의 static timing 로그에서는 y_1이 `ks`(폭 17)의 carry chain을 지나 3Y_16에 도착하는 데 76.67 τ가 걸린다. 이 경로의 첫 구간은 5절의 false path이고, false path를 없앤 실험 회로에서는 3Y가 65 τ에 도착한다. 기존 회로는 이후 selector에서 23.33 τ, tree 3 level에서 57.33 τ, final adder에서 61 τ를 쓴다. Encoder 출력 하나가 selector 18개를 구동하는 부하도 있지만 3Y adder보다 먼저 끝난다.

Radix-8이 쓸 만한지는 비교 대상에 따라 다르다. Radix-4 Booth와 비교하면 delay, area, energy를 모두 줄이므로 쓸 만하다. `array`와 비교하면 N = 16에서 area는 14% 작지만 delay는 15% 길고 energy는 45% 많다. 7절의 개선안을 적용한 radix-4 Booth는 N = 16에서 181.67 τ로 `booth8`보다 빠르다. 그래서 delay보다 area를 줄이는 것이 목표일 때 radix-8을 고를 이유가 있다. N이 커지면 row 수의 차이(N/2 + 1 대 ⌈(N + 1)/3⌉)가 벌어지고, 3Y adder의 logic depth는 log N으로만 늘어난다. 다만 delay에는 fanout과 load도 들어가고 CSA level 수의 차이가 계속 커진다는 보장은 없으므로, 이 경향은 측정한 범위에서만 확인했다. N = 32에서 `booth8`은 `booth`보다 static delay가 307.33 τ 대 350.33 τ로 12%, area가 75531 대 82059로 8%, energy가 21% 작아 N = 16보다 차이가 커졌다. N = 32의 `array`는 측정하지 않았다.

## 7. `booth`의 critical path

### 7.1 Critical path의 지연 원인

N = 16에서 `booth`의 critical path는 입력 x_2에서 출발해 row 1의 encoder와 weight 11의 selector를 지난다. 이후 carry-save tree 4 level과 32-bit `ks`를 거쳐 p_28에 도착한다. 표 4는 로그의 각 구간을 logical effort로 다시 계산한 결과다.

@table 표 4. N = 16의 `booth` critical path 손계산과 `sim/booth_16.txt` 비교
| 구간 | cell | C_{load} | gh | p | d | 로그 누적 |
| SINGLE | `XOR2` | 17 × 6 + 5 = 107 | 35.67 | 4 | 39.67 | 39.67 |
| DOUBLE | `NOR2` | 17 × 6 = 102 | 34 | 2 | 36 | 75.67 |
| selector | `AOI22` | 12 | 4 | 4 | 8 | 83.67 |
| selector | `XNOR2` | 24 | 8 | 4 | 12 | 95.67 |
| CSA level 1 … 3 | `XOR2` × 2 | 12, 24 | 4, 8 | 4, 4 | 3 × 20 | 155.67 |
| CSA level 4 | `XOR2` × 2 | 12, 16 | 4, 5.33 | 4, 4 | 17.33 | 173.00 |
| final adder | `ks` (32 bit) | | | | 64.67 | 237.67 |

SINGLE을 만드는 `XOR2`는 row 1의 selector 17개(j = 0 … 16)의 `AOI22` 입력과 DOUBLE을 만드는 `NOR2` 입력을 구동한다. Load는 17 × 6 + 5 = 107이고 delay는 107/3 + 4 = 39.67 τ다. DOUBLE의 `NOR2`도 `AOI22` 입력 17개를 구동해 36 τ가 걸린다. 두 cell이 직렬로 연결돼 있어 encoder에서만 75.67 τ를 쓴다. 이 값은 전체 delay의 32%로 carry-save tree 4 level의 77.33 τ와 비슷하다. 반면 `array`의 partial product는 `NAND2`와 `INV`로 12 τ면 끝난다. Unit-size cell만 쓰는 모델에서는 encoder 출력의 fanout이 N + 1에 비례해 커지므로, N이 클수록 encoder가 tree에서 아낀 시간을 더 많이 상쇄한다. N = 8에서는 encoder가 43.67 τ를 쓴다.

### 7.2 개선 방법과 측정

Encoder를 selector G개마다 하나씩 복제하면 SINGLE의 load가 6G + 5, DOUBLE의 load가 6G로 줄어든다. 복제는 encoder 입력인 x의 pin에 부하를 더한다. 하지만 이 모델에서 입력 pin은 load와 관계없이 delay가 0이다. 복제 구조를 `report/exp/booth_fast_mult.v`에 따로 만들어 G를 바꿔 가며 측정했다. 이 파일은 실험용이라 제출하는 `src`에는 넣지 않았다.

@table 표 5. Encoder 하나가 맡는 selector 수 G에 따른 `booth`의 변화(N = 16). G = 17은 원래의 `booth`와 같다.
| G | static delay (τ) | cells | area | energy | 전이/cell |
| 17 (`booth`) | 237.67 | 1440 | 22605 | 21516.8 | 1.53 |
| 5 | 189.67 | 1509 | 23925 | 18175.6 | 1.21 |
| 3 | 181.67 | 1555 | 24805 | 16691.5 | 1.08 |
| 2 | 177.67 | 1624 | 26125 | 16176.9 | 1.01 |
| 1 | 173.67 | 1808 | 29645 | 16207.5 | 0.93 |

G = 1이면 SINGLE과 DOUBLE의 delay가 (11/3 + 4) + (6/3 + 2) = 11.67 τ로 줄어 75.67 τ보다 64 τ 짧아진다. 측정한 173.67 τ는 237.67 τ에서 정확히 64 τ를 뺀 값이다. G = 3은 area 9.7%를 더 써서 delay를 24% 줄였다. 이때 area 24805와 delay 181.67 τ는 둘 다 `array`의 25521과 190.33 τ보다 작다. Energy는 원래 `booth`보다 22% 줄었고 전이/cell은 1.53에서 1.08로 내려갔다. Encoder 출력이 일찍 확정돼 selector의 glitch가 줄어든 결과로 본다. Glitch만 따로 세지는 않았다. N = 8에서도 G = 1은 177 τ를 145 τ로 줄였다.

큰 encoder cell이나 `INV` buffer tree로 fanout을 나눌 수도 있지만 이 cell library에는 크기 조절이 없다. Encoder를 거치지 않는 마지막 row(x_{N−1} · y)는 일찍 도착한다. 이 row를 tree의 앞 level에서 먼저 처리하고, encoder를 거쳐 늦게 도착하는 row가 CSA level을 적게 거치도록 배치하면 경로 일부를 숨길 수 있다. 다만 `pp_reduce`는 row 순서대로 3개씩 묶으므로 이 방법은 row 순서를 바꾸는 정도로만 적용할 수 있다. 이 두 방법은 측정하지 않았다.

## 8. 모델의 한계

이 모델에서 입력 pin은 load와 관계없이 delay가 0이다. `array`는 x_i와 y_j를 각각 N개의 `NAND2`에 연결하는데 이 fanout 비용이 계산에 들어가지 않는다. `booth8`의 N = 16 경로에서도 y_1 pin의 load가 134이지만 delay는 0이다. 실제 chip에서는 입력 driver가 이 부하를 구동해야 하므로 `array`의 delay가 더 길어지고 encoder 복제의 비용도 커진다.

Cell은 모두 unit size라 fanout이 큰 node를 크기로 해결할 수 없다. 7절의 encoder 문제는 이 제약에서 커진 면이 있다. 배선 capacitance도 계산하지 않는다. Booth의 encoder 출력은 한 row 전체에 걸친 긴 배선을 구동하므로 실제로는 부하가 더 크다. Energy는 switching 성분만 계산하며 glitch는 transition 수에 포함한다. Short-circuit current와 leakage는 빠져 있다. Static timing은 경로를 활성화하는 입력이 있는지 확인하지 않는다. 그래서 `booth8`에서는 어떤 입력으로도 활성화되지 않는 false path를 최장 경로로 보고했다(5절).

## 9. 정리

세 회로는 N ≤ 8의 전수 검사를 포함해 평가 조건의 N = 16까지, 그리고 N = 32에서 모두 통과했다. 이 모델에서 radix-4 Booth는 row와 tree level을 줄였지만 encoder의 fanout 때문에 `array`보다 느렸다. Sign-extension trick은 delay를 유지한 채 N = 16에서 area를 11.6% 줄였다. Radix-8은 radix-4보다 delay, area, energy가 모두 작았다. 대신 3Y adder가 critical path를 결정했고, static timing이 보고한 이 경로는 false path로 시작했다. `booth`의 encoder를 selector 3개마다 복제하면 N = 16에서 181.67 τ가 되어 `array`보다 빠르고 작아졌다. 손계산은 로그의 encoder delay 75.67 τ와 개선 폭 64 τ를 재현했다.
