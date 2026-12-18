# EC4202 Term Project: Gate-Level Adders and Booth Multipliers

EC4202 Digital Integrated Circuits 텀 프로젝트다. 과제 kit의 cell library만으로 gate-level adder와 multiplier를 Verilog로 만들고, kit simulator로 delay, area, energy를 비교했다.

| | Part 1: Adders | Part 2: Booth Multipliers |
|---|---|---|
| 구현 | adder 10종 (`skip` `cla` `csel` `cinc` `ks` `sk` `bk` `hc` `lf` `kn`) | `booth_naive`, `booth`(radix-4), `booth8`(radix-8) |
| 검증 | 33회 PASS (11종 × N = 16, 32, 64) | 34회 PASS (N ≤ 8 전수 검사 포함) |
| 핵심 결과 | N = 64에서 `ks` 102 τ로 최속 | `booth8`이 Booth 중 delay, area, energy 모두 최소 |
| 보고서 | [영문 PDF](report/part1_report_en.pdf), [한글 PDF](report/part1_report_ko.pdf) | [한글 PDF](report/part2_report_ko.pdf) |
| 상태 | 제출 완료 | 제출 파일 완성, 마감 12/20(일) 23:59 |

![과제 개요: 입력 a, b, cin이 adder netlist를 거쳐 simulator에서 기능, delay, area, energy로 측정된다](docs/img/overview.svg)

## 평가 모델 (두 파트 공통)

- **Delay:** logical effort d = gh + p. cell은 모두 unit size라 gh = C_load / 3이다. output pin load는 12다.
- **Area:** transistor width 합
- **Energy:** 모든 node에서 (transition / 2)(C_load + C_par)를 더하고 random 연산으로 평균
- 쓰지 않는 cell은 simulator가 지우고, 상수 입력은 단순화한다.
- 입력 pin은 load와 관계없이 delay가 0이다. 배선 capacitance는 계산하지 않는다.

---

## Part 1: Adders

### 결과

![N = 64 static delay 막대그래프: ks 102, hc 110, kn 118, lf 152.33, bk 163.33, sk 194, cla 257, csel 286, cinc 294, rca 766, skip 924(관측 298)](docs/img/delay_N64.svg)

| N = 64 | 가장 빠름 | 균형 | area 최소 |
|---|---|---|---|
| 설계 | `ks` 102 τ | `hc` 110 τ, area는 `ks`의 69% | `rca` 5184 (766 τ) |

- prefix adder 6종이 group adder 4종보다 모두 빠르다. 차이는 N이 클수록 커진다.
- `sk`는 level 수가 최소인데도 `bk`보다 느리다. 한 node의 fanout이 N/2 + 1이라 unit-size 모델에서 delay가 커진다.
- `skip`의 static delay 924 τ는 실제로 일어날 수 없는 false path다. testbench가 관측한 최대는 298 τ다.
- 전체 수치: [`results/part1.csv`](results/part1.csv), delay 대 area 산점도: [N = 16](results/delay_area_N16.png), [N = 32](results/delay_area_N32.png), [N = 64](results/delay_area_N64.png)

### 구현 구조

**Prefix adder**
- **bitwise:** p_i = a_i XOR b_i, g_i = a_i b_i. bit 0은 cin을 접어 넣는다: G_0 = maj(a_0, b_0, cin)
- **black cell:** G = G_hi + P_hi G_lo (AOI21 + INV), P = P_hi P_lo (NAND2 + INV)
- **sum:** s_i = p_i XOR G(i−1:0)
- adder마다 다른 것은 level별로 어느 bit와 결합하는지뿐이다. `ks`를 뺀 5종은 이 규칙을 `lo(l, i)` 함수 하나로 정한다.

![Kogge-Stone prefix tree, N = 8](docs/img/ks_tree.svg)

**Group adder** (4-bit group, group 수 K = N/4)
- **skip:** group P가 1이면 carry가 MUX로 group을 건너뛴다.
- **cla:** group G, P로 다음 group carry를 AO21 하나로 구한다.
- **csel:** carry-in 0과 1 두 벌로 ripple한 뒤 MUX로 고른다.
- **cinc:** group 안에서 prefix를 먼저 구하고 이전 group carry로 한 번에 보정한다.

---

## Part 2: Booth Multipliers

N × N unsigned multiplier다. 회로는 partial-product row만 만든다. row 합은 kit의 `pp_reduce`(3:2 CSA tree + Part 1의 `ks`)가 계산한다. 그래서 row 수가 tree level 수를 정한다.

### 설계

- **`booth_naive`:** radix-4 Booth. row마다 부호를 bit 2N − 1까지 복사한다.
- **`booth`:** 같은 row에 sign-extension trick을 적용한다. row 0은 s s s̄, 나머지 row는 s̄ 1만 붙인다.
- **`booth8`:** 수업에서 다루지 않은 radix-8 Booth다. encoder, selector, row 배치, 부호 처리를 직접 설계했다.
  - row 수 R = ⌈(N+1)/3⌉. radix-4의 약 2/3이다.
  - 3Y는 `ks #(N+1)`로 Y + 2Y를 미리 구한다.
  - encoder 출력: ONE, TWO, THREE, FOUR, NEG
  - 부호: row 0은 s s s s̄, 나머지 row는 s̄ 1 1

![booth8 block diagram. 빨간 선은 N = 16의 static timing critical path다](report/fig/booth8_block.png)

### 결과

| 설계 | N | row | static (τ) | sim (τ) | area | energy |
|---|---|---|---|---|---|---|
| `array` (kit 기준) | 16 | 16 | 190.33 | 189.67 | 25521 | 12184.1 |
| `booth_naive` | 16 | 9 | 237.67 | 234.00 | 25573 | 22867.9 |
| `booth` | 16 | 9 | 237.67 | 234.00 | 22605 | 21516.8 |
| `booth8` | 16 | 6 | 218.33 | 197.33 | 22051 | 17672.2 |

![N = 8, 16의 area 대 static delay. 점선은 encoder 복제 개선안이다](results/delay_area_part2.png)

- **radix-4 Booth가 `array`보다 느리다.** encoder 출력 하나가 selector N + 1개를 구동한다. N = 16에서 encoder 구간만 75.67 τ다.
- **sign-extension trick**은 delay를 유지한 채 N = 16에서 area를 11.6% 줄였다.
- **`booth8`**은 radix-4보다 delay, area, energy가 모두 작다. 대신 3Y adder가 critical path를 정한다.
  - static timing이 보고한 경로는 false path로 시작한다. 3Y adder의 bit 0 generate가 항상 0이라 활성화되지 않는다.
  - false path를 없앤 실험 회로(`report/exp/booth8_tp_mult.v`)는 static delay가 218.33 → 210.33 τ로 줄었다.
- **개선 실험:** `booth`의 encoder를 selector G개마다 복제했다(`report/exp/booth_fast_mult.v`).
  - G = 1: 237.67 → 173.67 τ. 손계산한 개선 폭 64 τ와 정확히 일치한다.
  - G = 3: 181.67 τ, area 24805. `array`보다 빠르고 작다.
- 전체 수치: [`results/part2.csv`](results/part2.csv), 개선 실험: [`results/part2_exp.csv`](results/part2_exp.csv)

### 검증 범위

| 회로 | 실행한 N | 입력 쌍 전수 검사 |
|---|---|---|
| `booth_naive`, `booth` | 2, 4, 6, …, 16, 32 | N ≤ 8 |
| `booth8` | 4, 5, 6, …, 16, 32 | N ≤ 8 |
| `array` | 8, 16 | N = 8 |

- N > 8은 directed vector 5개 + random vector 500개다.
- 제출용 `src.zip`을 깨끗한 kit에 풀어 N = 8 PASS와 수치 일치를 다시 확인했다.

---

## 규칙

- `lib/cells.v`의 cell과 `lib/fa.v`의 `fa`, `ha`만 쓴다.
- `assign`은 이름 바꾸기와 상수 연결에만 쓴다. logic을 넣으면 "output not driven by a cell" ERROR가 난다.
- `parameter N`과 `generate` loop로 모든 폭을 지원한다.
- `lib/`, `tb/`, `run.*`는 수정하지 않는다.
- 통과 조건: `functional errors : 0 (PASS)` 출력, ERROR, WARNING, combinational loop 없음

## 실행

```sh
tools/check.sh ks 16 32 64           # adder 검증 (여러 N 한 번에)
tools/check.sh booth8 8 16           # multiplier 검증 (array booth_naive booth booth8)
tools/sweep.sh                       # Part 1: 11종 × N = 16/32/64 병렬 실행 → sim/
python tools/collect.py sim results/part1.csv     # 로그 → CSV (Part 2는 끝에 2)
python tools/plot.py results/part1.csv results    # Part 1 산점도, 표
python tools/plot_part2.py                        # Part 2 산점도
run.bat booth8 16                    # Windows 단일 실행
./run.sh ks 64 wave                  # macOS/Linux, waveform 포함
```

- 결과 로그는 `sim/<design>_<N>.txt`에 저장된다.
- 보고서: `python tools/build_report.py report/part2_report_ko.md report/part2_report_ko.docx` 후 Word에서 PDF로 저장

## 폴더

| 경로 | 내용 |
|---|---|
| `src/adder/` | Part 1 adder (제출 대상) |
| `src/mult/` | Part 2 multiplier (제출 대상) |
| `src.zip` | 제출용 `src/` 묶음 |
| `results/` | sweep 결과 CSV, 그래프 |
| `report/` | 보고서 원고(md), docx, pdf, 그림 |
| `report/exp/` | Part 2 개선 실험 회로 (제출하지 않음) |
| `tools/` | 검증, sweep, 그래프, 그림, 보고서 빌드 스크립트 |
| `docs/img/` | README 그림 (`tools/readme_figs.py`로 생성) |
