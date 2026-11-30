# Part 1 분석 노트 (보고서 작성용)

- 데이터: [results/part1_table.md](../results/part1_table.md), [results/part1.csv](../results/part1.csv), `sim/<d>_<N>.txt`
- 조건: tb 기본값(directed 6개 + random 2000개), 모든 gate unit size, output pin load 12
- 33회(11 design × $N$ = 16, 32, 64) 전부 `functional errors : 0 (PASS)`

## 1. Static timing vs simulation

| design | $N$=16 sim / static | $N$=32 sim / static | $N$=64 sim / static |
|---|---|---|---|
| skip | 130 / **228** | 186 / **460** | 298 / **924** |
| 나머지 10종 | 같음 (차이 ≤ 0.01τ, 반올림) | 같음 | 같음 |

### 1.1 skip이 다른 이유: false path
- **static timing이 고른 경로** (`sim/skip_16.txt` critical path)
  - group마다 ripple 4단(MAJI+INV) → MUX2I의 `a` 입력(ripple carry-out) → INV → 다음 group ripple
  - 즉, carry가 모든 group 안을 전부 ripple로 통과한다고 가정
  - group 하나당 $3 \times (5+7) + (5+3) + (5+9) = 58\tau$가 쌓여서 rca(190τ)보다도 느린 228τ
- **이 경로는 실제로 활성화될 수 없음**
  - carry가 group 4 bit를 전부 ripple로 통과하려면 $p_0 = p_1 = p_2 = p_3 = 1$이어야 함
  - 그런데 그 경우 group $P = 1$ → mux는 `b`(skip 경로, $c_{g,k}$)를 고름
  - 반대로 mux가 ripple 출력(`a`)을 고르는 건 $P = 0$일 때 → group 안 어딘가에서 carry가 generate 또는 kill → $c_{g,k}$가 group 끝까지 가지 못함
  - 결론: "group 안 ripple 전체 통과 + mux의 a 입력" 경로는 **false path**
- **실제 최악 경로** (sim 130τ, 입력 `a=ffff b=0001 cin=0`)
  - bit 0에서 carry generate → group 0 안 ripple → group 1, 2의 skip mux → 마지막 group 안 ripple
  - lecture slide 18-19의 carry-skip delay 식이 가정하는 경로와 같음
- **static timing 도구의 한계**
  - 논리값을 보지 않고 구조상 연결만 따라가서 최장 경로를 찾음
  - 실제 설계에서는 false path를 timing exception으로 지정해 제외함

### 1.2 나머지 adder는 왜 같은가
- directed 벡터 `a=ff..f, b=0, cin=1`이 bit 0부터 MSB까지 carry를 전부 전파시킴
  - prefix adder: bit 0의 $G$가 모든 level을 거쳐 cout까지 가는 경로가 그대로 최악 경로
  - cla, csel, cinc도 같은 벡터나 `7f..f + 1`에서 최악 경로가 활성화됨
- 따라서 random 벡터가 최악 경로를 못 찾은 경우는 없음 (sim = static)

## 2. 손계산 ($d = gh + p$)

- 모델: $C_{in} = 3g$ (unit size) → $h = C_{load}/(3g)$ → $gh = C_{load}/3$
- `sim/ks_16.txt` critical path에서 3단 확인

| 단 | cell | $C_{load}$ | $gh$ | $p$ | $d$ | 출력값 |
|---|---|---|---|---|---|---|
| bit 0 $G$ | INV | 36 | $36/3 = 12$ | 1 | 13 | 13.00 ✓ |
| level 0, bit 1 | AOI21 | 3 | $3/3 = 1$ | $7/3$ | 3.33 | 3.33 ✓ |
| bit 0 fold | MAJI | 3 | 1 | 4 | 5 | 5.00 ✓ |

- **INV load 36의 구성**
  - $s_1$의 XOR2 입력 1개: 12
  - level 0~3에서 bit 0을 lower operand로 쓰는 AOI21 `b` 입력 4개: $4 \times 6 = 24$
  - 합 36 → KS는 bit 0의 fanout이 $\log_2 N + 1$
- **경로 전체:** $5 + 13 + (3.33 + 11) + (3.33 + 9) + (3.33 + 7) + (3.33 + 5) = 63.33\tau$ ✓
  - INV load가 30 → 24 → 18 → 12로 줄어드는 이유: 상위 level일수록 그 노드를 쓰는 cell이 적어짐

### 2.1 Sklansky가 $N$=64에서 느린 이유 (`sim/sk_64.txt`)
- level 4, bit 31의 INV load 204 → $gh = 68$, $d = 69\tau$ (경로 194τ 중 1/3)
  - 204 = AOI21 `b` 입력 32개 × 6 + XOR2 12
  - Sklansky의 max fanout $N/2 + 1 = 33$ 그대로
- unit size 모델에는 buffer·sizing이 없어서 fanout이 곧 delay
  - 그래서 level 수는 $\log_2 N$으로 최소인데도 $N$=64에서 bk(163τ)보다 느림(194τ)

## 3. Lecture 13 slide 37과 비교

### 3.1 Cell 수 (prefix 결합 cell = AOI21 수)

| design | slide 37 | 우리 식 | $N$=16 | $N$=32 | $N$=64 |
|---|---|---|---|---|---|
| bk | $\approx 2N$ | $2N - 2 - \log_2 N$ | 26 | 57 | 120 |
| sk | $0.5N\log_2 N$ | $\frac{N}{2}\log_2 N$ | 32 | 80 | 192 |
| ks | $\approx N\log_2 N$ | $N\log_2 N - N + 1$ | 49 | 129 | 321 |
| hc | — | $\frac{N}{2}\log_2 N$ | 32 | 80 | 192 |
| lf | — | $\frac{N}{4}\log_2\frac{N}{2} + N - 1$ | 27 | 63 | 143 |
| kn | — | ks와 같음 | 49 | 129 | 321 |

- 측정값이 전부 우리 식과 정확히 일치
- slide 37의 BK·KS는 근사식이라 작은 항 차이만 있음

### 3.2 Logic level, fanout → delay 순위

| design | logic levels | max fanout ($2^f + 1$) | $N$=64 static delay | 순위 |
|---|---|---|---|---|
| ks | $\log_2 N$ = 6 | 2 | 102 | 1 |
| hc | $\log_2 N + 1$ = 7 | 2 | 110 | 2 |
| kn | $\log_2 N$ = 6 | 3 (마지막 level lateral 2) | 118 | 3 |
| lf | $\log_2 N + 1$ = 7 | $N/4 + 1$ | 152 | 4 |
| bk | $2\log_2 N - 1$ = 11 | 2 | 163 | 5 |
| sk | $\log_2 N$ = 6 | $N/2 + 1$ | 194 | 6 |
| cla | group carry $N/4$ serial | — | 257 | 7 |
| csel | $N/4$ mux serial | — | 286 | 8 |
| cinc | $N/4 + 2$ | — | 294 | 9 |
| rca | $N - 1$ | — | 766 | 10 |
| skip | $N/4 + 5$ | — | 924 | — (sim 298) |

- slide 37 결론 "tree 기반이 빠르다"와 일치
  - prefix 6종이 group 4종보다 빠름, $N$이 클수록 격차 증가
- slide와 다른 점: **sk**
  - slide는 level 수만 보면 ks와 같은 $\log_2 N$
  - 우리 모델은 fanout이 delay에 바로 들어가서 $N$=64에서 bk보다 느림
- **kn vs ks:** 마지막 level의 lateral fanout 2 때문에 kn이 조금 느림. 대신 wiring track이 절반 (우리 모델에는 wire가 없어서 장점이 안 보임)

### 3.3 Area · energy
- area 순위($N$=64): rca < skip < cinc < bk < cla < lf < csel < sk = hc < ks = kn
- energy는 area와 거의 같은 순서 (prefix adder는 XOR2가 energy의 약 50%)
- trade-off 결론 (그래프 `results/delay_area_N*.png`)
  - Pareto front($N$=64): rca → cinc → bk → lf → hc → ks
  - hc: ks의 약 70% area로 delay는 8%만 증가 → 균형이 가장 좋음
  - cla, csel, sk, kn, skip(static 기준)은 front 밖

### 3.4 $N$에 따른 증가 ($N$ = 16 → 32 → 64)
- rca: 190 → 382 → 766 ($\times 2$, 선형)
- group adder: 대략 $N/4$에 선형 (cla 109 → 158 → 257)
- prefix: 거의 $\log_2 N$에 비례 (ks 63 → 82 → 102, doubling마다 약 +19τ)

## 4. 모델 한계
- **wire capacitance 없음:** ks의 $N/2$ track 배선, sk의 긴 fanout wire 비용이 반영 안 됨 → ks·kn이 실제보다 유리하게 나옴
- **gate sizing 없음 (전부 unit size):** 큰 fanout 노드에 큰 gate나 buffer를 쓰면 sk·lf의 delay가 크게 줄어듦
- **입력 순서·내부 노드 효과 없음:** $p$가 입력 pin과 무관하게 고정
- **power:** switching energy만 계산. short-circuit, leakage 없음. glitch는 transition 수에 포함
- **공정 변동, 온도, 전압 변동 없음**
- **static timing이 false path를 구분 못 함** (skip, 1.1절)
