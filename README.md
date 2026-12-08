# EC4202 Term Project Part 1: Adders

Gate-level adder 10종을 Verilog로 구현하고 과제 kit의 simulator로 delay, area, energy를 비교한 과제다.

![과제 개요: 입력 a, b, cin이 adder netlist를 거쳐 simulator에서 기능, delay, area, energy로 측정된다](docs/img/overview.svg)

## 진행 상황

![Task 1~9 진행: 환경, 구현, sweep, 분석, 보고서 모두 완료](docs/img/flow.svg)

- **구현:** group adder 4종(`skip` `cla` `csel` `cinc`)과 prefix adder 6종(`ks` `sk` `bk` `hc` `lf` `kn`)
- **검증:** 11종(기준 `rca` 포함) × N = 16, 32, 64, 총 33회 모두 PASS
  - `ks`는 Part 2에서 재사용하므로 N = 2, 3, 4, 5, 7, 8, 12, 17에서도 PASS
- **보고서:** [영문 PDF](report/part1_report_en.pdf), [한글 PDF](report/part1_report_ko.pdf)
- **제출 파일:** `src.zip` (`src/adder/*.v` 11개)
  - 깨끗한 kit에 풀어 11종 N = 16 PASS 재확인
- **남은 일:** LMS 제출(직접), 마감 12/13(일) 23:59

## 결과 한눈에 보기

![N = 64 static delay 막대그래프: ks 102, hc 110, kn 118, lf 152.33, bk 163.33, sk 194, cla 257, csel 286, cinc 294, rca 766, skip 924(관측 298)](docs/img/delay_N64.svg)

| N = 64 | 가장 빠름 | 균형 | area 최소 |
|---|---|---|---|
| 설계 | `ks` 102 τ | `hc` 110 τ, area는 `ks`의 69% | `rca` 5184 (766 τ) |

- prefix adder 6종이 group adder 4종보다 모두 빠르다. 차이는 N이 클수록 커진다.
- `sk`는 level 수가 최소인데도 `bk`보다 느리다. 한 node의 fanout이 N/2 + 1이라 unit-size 모델에서 delay가 커진다.
- `skip`의 static delay 924 τ는 실제로 일어날 수 없는 false path다. testbench가 관측한 최대는 298 τ다.
- 전체 수치: [`results/part1.csv`](results/part1.csv), delay 대 area 산점도: [N = 16](results/delay_area_N16.png), [N = 32](results/delay_area_N32.png), [N = 64](results/delay_area_N64.png)

## 평가 모델

- **Delay:** logical effort d = gh + p. cell은 모두 unit size라 gh = C_load / 3이다. output pin load는 12다.
- **Area:** transistor width 합
- **Energy:** 모든 node에서 (transition / 2)(C_load + C_par)를 더하고 random 연산 2000회로 평균
- 쓰지 않는 cell은 simulator가 지우고, 상수 입력은 단순화한다.

## 구현 구조

### Prefix adder 공통 구조
- **bitwise:** p_i = a_i XOR b_i, g_i = a_i b_i
  - bit 0은 cin을 접어 넣는다: G_0 = maj(a_0, b_0, cin)
- **black cell:** G = G_hi + P_hi G_lo (AOI21 + INV), P = P_hi P_lo (NAND2 + INV)
- **sum:** s_i = p_i XOR G(i−1:0)
- adder마다 다른 것은 level별로 어느 bit와 결합하는지뿐이다. `ks`를 뺀 5종은 이 규칙을 `lo(l, i)` 함수 하나로 정한다.

![Kogge-Stone prefix tree, N = 8](docs/img/ks_tree.svg)

### Group adder 공통 구조
- 4-bit group, group 수 K = N/4
- **skip:** group P가 1이면 carry가 MUX로 group을 건너뛴다.
- **cla:** group G, P로 다음 group carry를 AO21 하나로 구한다.
- **csel:** carry-in 0과 1 두 벌로 ripple한 뒤 MUX로 고른다.
- **cinc:** group 안에서 prefix를 먼저 구하고 이전 group carry로 한 번에 보정한다.

## 규칙
- `lib/cells.v`의 cell과 `lib/fa.v`의 `fa`, `ha`만 쓴다.
- `assign`은 이름 바꾸기와 상수 연결에만 쓴다. logic을 넣으면 "output not driven by a cell" ERROR가 난다.
- `parameter N`과 `generate` loop로 모든 폭을 지원한다.
- `lib/`, `tb/`는 수정하지 않는다.

## 검증 기준
- testbench 기본값: directed vector 6개 + random vector 2000개
- 통과 조건: `functional errors : 0 (PASS)` 출력, ERROR, WARNING, combinational loop 없음

## 실행
```sh
tools/check.sh ks 16 32 64      # 여러 N 한 번에 검증
tools/sweep.sh                  # 11종 × N = 16/32/64 병렬 실행 → sim/
python tools/collect.py sim results/part1.csv   # 로그 → CSV
python tools/plot.py results/part1.csv results    # 산점도, 표
run.bat ks 64                   # Windows 단일 실행
./run.sh ks 64 wave             # macOS/Linux, waveform 포함
```
- 결과 로그는 `sim/<design>_<N>.txt`에 저장된다.

## 폴더
| 경로 | 내용 |
|---|---|
| `src/adder/` | 구현한 adder (제출 대상) |
| `results/` | sweep 결과 CSV, 산점도 |
| `report/` | 보고서 원고(md), docx, pdf, 그림 |
| `tools/` | 검증, sweep, 그래프, 보고서 빌드 스크립트 |
| `docs/img/` | README 그림 (`tools/readme_figs.py`로 생성) |
