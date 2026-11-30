# EC4202 Term Project — Part 1: Adders

Gate-level adder 10종을 구현하고 delay·area·energy를 비교하는 과제.

![workflow](docs/img/flow.svg)

## 마감
- **Part 1 (이 레포):** 12/13(일) 23:59
  - 제출물: `src.zip` (`src/adder/` 폴더) + PDF 보고서
- **Part 2 (Booth multiplier):** 12/20
  - Part 1의 `ks.v`를 final adder로 재사용 → ks는 모든 $N \ge 2$에서 동작해야 함

## 규칙
- **사용 가능한 cell**
  - `lib/cells.v`의 cell만 사용
  - `lib/fa.v`의 `fa` / `ha`도 사용 가능
- **`assign` 사용 범위**
  - 이름 바꾸기·상수 연결에만 사용
  - logic을 넣으면 "output not driven by a cell" ERROR 발생
- **parameter**
  - `parameter N`과 `generate` loop로 모든 폭 지원
- **이름 규칙**
  - SystemVerilog keyword를 이름으로 쓰지 않음
  - generate block 이름을 port 이름과 같게 짓지 않음
- **수정 금지:** `lib/`, `tb/`

## 평가 모델
- **Delay:** logical effort $d = gh + p$
  - $C_{in} = 3g$ → $d = C_{load}/3 + p$
  - output pin load = 12
- **Area:** transistor width 합
- **Energy:** $\sum \frac{\text{transitions}}{2}(C_{load}+C_{par})$
- 안 쓰는 cell은 simulator가 자동 제거, 상수 입력은 단순화

## 구현할 adder

| 종류 | adder | 상태 |
|---|---|---|
| reference | `rca` | 제공됨 |
| group | `skip` `cla` `csel` `cinc` | ✅ N=16/32/64 PASS |
| prefix | `ks` | ✅ N=2~17, 32, 64 PASS |
| prefix | `sk` `bk` | ✅ N=16/32/64 PASS |
| prefix | `hc` `lf` `kn` | ✅ N=16/32/64 PASS |

### Prefix adder 공통 구조
- **bitwise:** $p_i = a_i \oplus b_i$, $g_i = a_i b_i$
  - bit 0은 cin을 접어 넣음: $G_0 = \text{maj}(a_0, b_0, c_{in})$
- **black cell:** $G = G_h + P_h G_l$ (AOI21+INV), $P = P_h P_l$ (NAND2+INV)
- **sum:** $s_i = p_i \oplus G_{i-1:0}$
- **adder별 차이:** level별로 어느 bit와 결합하는지만 다름
  - ks: $i \ge 2^l$이면 $i - 2^l$과 결합

![Kogge-Stone tree](docs/img/ks_tree.svg)

### Group adder 공통 구조
- 4-bit group, group 수 $K = N/4$
- **skip:** group P가 1이면 carry를 MUX로 건너뜀
- **csel:** cin=0/1 두 벌 ripple 후 MUX로 선택
- **cla:** group G, P로 carry를 미리 계산
- **cinc:** group 안 prefix + group carry 하나로 전체 보정

## 할 일 (Task 1~9)
1. [x] **환경:** Icarus Verilog 확인, `tools/check.sh` 작성
2. [x] **ks**
3. [x] **sk, bk**
4. [x] **hc, lf, kn**
5. [x] **skip, csel**
6. [x] **cla, cinc**
7. [x] **sweep:** 10종 × N=16/32/64 결과 수집
   - `results/part1.csv`, 표, delay-vs-area 그래프
8. [x] **분석** → [report/analysis_notes.md](report/analysis_notes.md)
   - static timing vs simulation delay (skip의 false path)
   - hand calculation 대조
   - 강의 slide 37 비교, 모델 한계
9. [ ] **보고서:** md → PDF, PASS 캡처, `src.zip` 생성
   - LMS 제출은 직접

## 검증 기준
- tb 기본값: directed 6개 + random 2000개
- **통과 조건**
  - `functional errors : 0 (PASS)` 출력
  - ERROR / WARNING / loop 없음
- **N 범위**
  - 각 adder는 N=16, 32, 64
  - ks는 2의 거듭제곱이 아닌 N도 확인

## 실행
```sh
tools/check.sh ks 16 32 64      # 검증 (여러 N 한 번에)
run.bat ks 64                   # Windows 단일 실행
./run.sh ks 64 wave             # macOS/Linux, waveform 포함
```
- 결과는 `sim/<design>_<N>.txt`에 저장
- Part 2 multiplier: `array booth_naive booth booth8` (default N=8)
